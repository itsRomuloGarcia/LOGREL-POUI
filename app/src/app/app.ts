import { HttpErrorResponse } from '@angular/common/http';
import { AfterViewInit, Component, ElementRef, inject, OnDestroy, ViewChild } from '@angular/core';
import { ProAppConfigService, ProJsToAdvplService } from '@totvs/protheus-lib-core';
import { firstValueFrom, Subscription } from 'rxjs';
import { errosTela } from './erros';
import { LogService, mensagemErro, semToken } from './log.service';
import { Painel } from './painel';
import { sessaoNaAbertura } from '../sessao-protheus';

function isoHoje(): string {
  const d = new Date();
  const p = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

// Casca Angular: chama a API pelo HttpClient (a protheus-lib-core poe o token
// do usuario e a empresa/filial) e entrega os dados ao Painel, que desenha a tela.
@Component({
  selector: 'app-root',
  template: '<div #raiz></div>',
})
export class App implements AfterViewInit, OnDestroy {
  private readonly log = inject(LogService);
  private readonly proConfig = inject(ProAppConfigService);
  private readonly advpl = inject(ProJsToAdvplService);
  @ViewChild('raiz', { static: true }) raiz!: ElementRef<HTMLElement>;
  private painel!: Painel;
  private consulta?: Subscription;
  private ultimoErro = '';
  private versaoApi = '';
  /** versao do job JAMEFENT que o REST esta rodando (jamefVerif.versaoJob, desde 2026-12-06c) */
  private versaoJob = '';
  private faltando: string[] = [];

  ngAfterViewInit(): void {
    const ate = isoHoje();
    // Padrao: 01/01 do ano anterior ate hoje (acumulado anual com comparacao)
    const de = `${Number(ate.slice(0, 4)) - 1}-01-01`;
    this.painel = new Painel(
      this.raiz.nativeElement,
      {
        carregar: (d, a, s) => this.carregar(d, a, s),
        salvar: (r, d, o) => this.guardarErro('Salvar pedido', firstValueFrom(this.log.salvar(r, d, o))),
        salvarCusto: (d) => this.guardarErro('Salvar cobrança de frete', firstValueFrom(this.log.salvarCusto(d))),
        salvarEnvio: (d) => this.guardarErro('Salvar envio', firstValueFrom(this.log.salvarEnvio(d))),
        historico: (p) => this.guardarErro('Histórico do pedido', firstValueFrom(this.log.historico(p))).then((r) => r?.historico || []),
        buscarPedidos: (n) => this.guardarErro('Buscar pedidos', firstValueFrom(this.log.buscarPedidos(n))).then((r) => r?.pedidos || []),
        jamef: (p, nf, s) => this.guardarErro('Rastreio na Jamef', firstValueFrom(this.log.jamef(p, nf, s))),
        // entregas da Jamef: verificacao em lotes e acao da logistica (RESTLOGREL >= 2026-12-06b)
        verificarJamef: (c, t) => this.guardarErro('Verificar entregas na Jamef', firstValueFrom(this.log.verificarJamef(c, t))),
        acaoJamef: (d) => this.guardarErro(`Entrega da Jamef do pedido (NF ${d.nf})`, firstValueFrom(this.log.acaoJamef(d))),
        // aba Produtos e embalagens (RESTLOGREL >= 2026-12-04b)
        produtos: {
          listar: (m) => this.guardarErro('Produtos e embalagens', firstValueFrom(this.log.produtos(m))),
          salvar: (p, v) => this.guardarErro(`Salvar embalagem do produto ${p}`, firstValueFrom(this.log.salvarProduto(p, v))),
          mensagemErro: (e) => mensagemErro(e),
        },
        mensagemErro: (e) => mensagemErro(e),
        diagnostico: () => firstValueFrom(this.log.baseRest$).then((b) => this.diagnostico(b)),
        fechar: this.dentroProtheus() ? () => this.proConfig.callAppClose() : null,
        // DANFE: o LOGRELAPP.PRW (JsToAdvpl) chama a rotina padrao da SPEDNFE
        nota: this.dentroProtheus() ? (acao, d) => this.advpl.jsToAdvpl(acao, JSON.stringify(d)) : null,
      },
      de,
      ate,
    );
    this.carregar(de, ate);
  }

  ngOnDestroy(): void {
    this.consulta?.unsubscribe();
    this.painel?.parar();
  }

  /** Guarda o erro de gravacao (status, URL e corpo da resposta) para o Diagnostico */
  private guardarErro<T>(acao: string, p: Promise<T>): Promise<T> {
    return p.catch((e: unknown) => {
      let corpo = '';
      if (e instanceof HttpErrorResponse) {
        corpo = ` | HTTP ${e.status} ${semToken(e.url ?? '')} | corpo: ${typeof e.error === 'string' ? e.error : JSON.stringify(e.error)}`.slice(0, 600);
      }
      this.ultimoErro = `${new Date().toLocaleTimeString('pt-BR')} ${acao}: ${mensagemErro(e)}${corpo}`;
      throw e;
    });
  }

  private dentroProtheus(): boolean {
    try {
      return this.proConfig.insideProtheus();
    } catch {
      return false;
    }
  }

  /** silencioso = atualizacao automatica: nao troca a tela por "Atualizando…" e, se falhar, mantem os dados */
  private carregar(de: string, ate: string, silencioso = false): void {
    this.consulta?.unsubscribe();
    if (!silencioso) this.painel.marcarCarregando();
    this.consulta = this.log.buscar(de, ate).subscribe({
      next: (r) => {
        this.versaoApi = r.versao || '(sem versao)';
        this.versaoJob = r.jamefVerif ? r.jamefVerif.versaoJob || '(anterior a 2026-12-06c)' : '(nao compilado)';
        this.faltando = r.camposFaltando || [];
        this.painel.definirDados(r);
      },
      error: (e) => {
        this.ultimoErro = `${new Date().toLocaleTimeString('pt-BR')} ${silencioso ? 'Atualizacao automatica' : 'Consulta'}: ${mensagemErro(e)}`;
        if (silencioso) this.painel.falhaAuto(mensagemErro(e));
        else this.painel.marcarErro(mensagemErro(e));
      },
    });
  }

  /** Sem console no Protheus: mostra o que a protheus-lib-core recebeu do FwCallApp */
  private diagnostico(baseRest: string): string {
    const ler = (f: () => unknown) => {
      try {
        const v = f();
        return typeof v === 'string' ? v : JSON.stringify(v, null, 2);
      } catch (e) {
        return `(erro: ${e})`;
      }
    };
    const ss = (k: string) => ler(() => sessionStorage.getItem(k));
    return [
      `Pagina: ${location.href}`,
      `Dentro do Protheus (insideProtheus): ${ler(() => this.proConfig.insideProtheus())}`,
      `REST usado pela tela (restLogrel): ${baseRest || '(vazio - caminho relativo)'}`,
      `Base do REST da lib (serverWithApiUrl): ${ler(() => this.proConfig.serverWithApiUrl)}`,
      `Navegador: ${navigator.userAgent}`,
      `Tamanho da janela: ${window.innerWidth} x ${window.innerHeight}`,
      `Versao do RESTLOGREL no REST: ${this.versaoApi || '(ainda nao carregou)'}`,
      `Versao do job da Jamef (JAMEFENT) no REST: ${this.versaoJob || '(ainda nao carregou)'}`,
      `Campos que faltam na SC5: ${this.faltando.length ? this.faltando.join(', ') : '(nenhum)'}`,
      `Ultimo erro do servidor: ${this.ultimoErro || '(nenhum)'}`,
      `Erros de JavaScript (${errosTela.length}):`,
      ...(errosTela.length ? errosTela.map((e) => '  ' + e) : ['  (nenhum)']),
      '',
      `ERPAPPCONFIG: ${ss('ERPAPPCONFIG')}`,
      `ProCompany: ${ss('ProCompany')}`,
      `ProBranch: ${ss('ProBranch')}`,
      `ERPTOKEN presente: ${sessionStorage.getItem('ERPTOKEN') ? 'sim' : 'nao'}`,
      `ERPTOKEN na abertura da tela: ${sessaoNaAbertura.tokenNaAbertura ? 'sim' : 'nao'}`,
      `Login por cookie do Protheus (fw-cookies-enabled): ${sessaoNaAbertura.modoCookie === null ? 'nao veio' : `veio "${sessaoNaAbertura.modoCookie}" (desligado pela tela, usa o token)`}`,
    ].join('\n');
  }
}
