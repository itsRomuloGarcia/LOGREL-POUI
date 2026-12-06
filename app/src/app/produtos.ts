import { baixar, lerArquivo } from './importar';
import { ProdGravaResposta, ProdVolume, Produto, ProdutosResposta } from './log.service';
import { csvCadastradas, csvModelo, csvResultado, LeituraImp, lerImportacao, ProdImp, TITULO, volTxt } from './produtos-imp';

// Aba "Produtos e embalagens" do LOGREL (04/12/2026, pedido do usuario): a
// logistica cadastra a embalagem de cada produto vendido (tabela ZLV, uma
// linha por volume: alguns modelos saem com a base em outro volume; itens
// pequenos vao varios por caixa). A cotacao de frete do LOGRASTRO usa o
// cadastro para calcular volumes, metragem cubica e peso.
// O historico (pedidos de um produto so com peso lancado) sugere o peso.
// A aba e um modulo proprio com o DOM preservado: o painel redesenha o
// conteudo a cada atualizacao automatica e so recoloca este elemento, sem
// perder o que esta sendo digitado. Todo texto passa por esc().

export interface ApiProdutos {
  listar(meses: number): Promise<ProdutosResposta>;
  salvar(produto: string, volumes: ProdVolume[]): Promise<ProdGravaResposta>;
  mensagemErro(e: unknown): string;
}

/** Volume em edicao: os campos como foram digitados */
interface Rascunho {
  descricao: string;
  altura: string;
  largura: string;
  comprimento: string;
  peso: string;
  unidades: string;
  especie: string;
}

type Situacao = 'todos' | 'sem' | 'com';

/** Importacao de embalagens por planilha (06/12/2026) */
interface Imp {
  etapa: 'colar' | 'previa' | 'gravando' | 'fim';
  texto: string;
  erro: string;
  leitura: LeituraImp | null;
  ver: 'todos' | 'gravar' | 'problema';
  feitos: number;
}
type Ordem = 'vendas' | 'codigo' | 'descricao' | 'ultima';

const MESES = [6, 12, 24, 36];
const LIMITE = 300;
const MAX_VOLS = 9;

const esc = (s: unknown) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c] as string);
const fmt = (s: string) => (/^\d{4}-\d{2}-\d{2}/.test(s || '') ? `${s.slice(8, 10)}/${s.slice(5, 7)}/${s.slice(0, 4)}` : '');
const nf = (x: number, casas = 0) => x.toLocaleString('pt-BR', { minimumFractionDigits: 0, maximumFractionDigits: casas });
/** numero para campo editavel: sem separador de milhar ("1500,5"), que o numBr le de volta */
const nfe = (x: number, casas = 0) => x.toLocaleString('pt-BR', { minimumFractionDigits: 0, maximumFractionDigits: casas, useGrouping: false });
const normal = (s: string) =>
  (s || '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toUpperCase();
/** "1.234,5" ou "48.5" -> numero (NaN se nao for numero) */
export const numBr = (s: string) => {
  const t = String(s ?? '').trim();
  if (!t) return NaN;
  const n = t.includes(',') ? t.replace(/\./g, '').replace(',', '.') : t;
  return /^-?\d+(\.\d+)?$/.test(n) ? Number(n) : NaN;
};

/** Carga de `qtd` unidades do produto: volumes = qtd / unidades por volume (para cima) de cada linha */
export function cargaDe(vols: ProdVolume[], qtd: number): { volumes: number; m3: number; peso: number } {
  let volumes = 0;
  let m3 = 0;
  let peso = 0;
  for (const v of vols) {
    const k = Math.ceil(qtd / Math.max(1, v.unidades || 1));
    volumes += k;
    m3 += (k * v.altura * v.largura * v.comprimento) / 1e6;
    peso += k * v.peso;
  }
  return { volumes, m3, peso };
}

const cargaTxt = (c: { volumes: number; m3: number; peso: number }) =>
  `${c.volumes} ${c.volumes === 1 ? 'volume' : 'volumes'} · ${nf(c.m3, 3)} m³ · ${nf(c.peso, 1)} kg`;

const vazio = (): Rascunho => ({ descricao: '', altura: '', largura: '', comprimento: '', peso: '', unidades: '1', especie: '' });
const deVolume = (v: ProdVolume): Rascunho => ({
  descricao: v.descricao || '',
  altura: nfe(v.altura, 1),
  largura: nfe(v.largura, 1),
  comprimento: nfe(v.comprimento, 1),
  peso: nfe(v.peso, 3),
  unidades: String(v.unidades || 1),
  especie: v.especie || '',
});

export class Produtos {
  private lista: Produto[] = [];
  private resp: ProdutosResposta | null = null;
  private carregando = false;
  private carregado = false;
  private erro = '';
  private aviso = '';
  private busca = '';
  private situacao: Situacao = 'todos';
  private ordem: Ordem = 'vendas';
  private meses = 12;
  private limite = LIMITE;
  /** produto aberto para edicao e os volumes como estao sendo digitados */
  private aberto = '';
  private rascunho: Rascunho[] = [];
  private original = '';
  private salvando = false;
  private erroEd = '';
  private tBusca = 0;
  private imp: Imp | null = null;

  constructor(
    private readonly raiz: HTMLElement,
    private readonly api: ApiProdutos,
  ) {
    this.raiz.innerHTML = `<section class="pilha pr">
      <div class="resumo" id="pr-kpis"></div>
      <section class="painel">
        <header><h2>Produtos e embalagens</h2><p>Medidas e peso de cada volume em que o produto viaja. A cotação de frete usa este cadastro para calcular volumes, metragem cúbica e peso.</p></header>
        <div class="corpo">
          <div class="pr-ctl">
            <div class="campo"><label for="pr-busca">Buscar</label><input id="pr-busca" type="search" placeholder="Código ou descrição"></div>
            <div class="campo"><label for="pr-sit">Mostrar</label><select id="pr-sit"><option value="todos">Todos</option><option value="sem">Sem embalagem</option><option value="com">Com embalagem</option></select></div>
            <div class="campo"><label for="pr-ord">Ordem</label><select id="pr-ord"><option value="vendas">Mais vendidos</option><option value="ultima">Venda mais recente</option><option value="codigo">Código</option><option value="descricao">Descrição</option></select></div>
            <div class="campo"><label for="pr-meses">Vendidos nos últimos</label><select id="pr-meses">${MESES.map((m) => `<option value="${m}" ${m === 12 ? 'selected' : ''}>${m} meses</option>`).join('')}</select></div>
            <div class="campo campo-limpar"><button type="button" class="btn" data-pr="atualizar">Atualizar</button></div>
            <div class="campo campo-limpar"><button type="button" class="btn" data-pr="imp">Importar embalagens</button></div>
          </div>
          <div id="pr-msg" aria-live="polite"></div>
          <div id="pr-tab"></div>
        </div>
      </section>
    </section>
    <div id="pr-imp"></div>`;
    this.ligar();
  }

  /** Chamado pelo painel ao abrir a aba: consulta na 1a vez */
  mostrar(): void {
    if (!this.carregado && !this.carregando) void this.carregar();
  }

  /** Ha embalagem sendo digitada e nao salva (o painel nao atualiza nem troca de aba sem perguntar) */
  ocupado(): boolean {
    return this.salvando || !!this.imp || (!!this.aberto && this.sujo());
  }

  // ---------- dados ----------
  private async carregar(): Promise<void> {
    this.carregando = true;
    this.erro = '';
    this.desenhar();
    try {
      const r = await this.api.listar(this.meses);
      this.resp = r;
      this.lista = r.produtos || [];
      this.carregado = true;
      if (this.aberto && !this.lista.some((p) => p.produto === this.aberto)) this.fecharEditor();
    } catch (e) {
      this.erro = this.api.mensagemErro(e);
    } finally {
      this.carregando = false;
      this.desenhar();
    }
  }

  private filtrados(): Produto[] {
    const q = normal(this.busca.trim());
    const l = this.lista.filter((p) => {
      if (this.situacao === 'sem' && p.volumes.length) return false;
      if (this.situacao === 'com' && !p.volumes.length) return false;
      return !q || normal(`${p.produto} ${p.descricao}`).includes(q);
    });
    const por: Record<Ordem, (a: Produto, b: Produto) => number> = {
      vendas: (a, b) => b.pedidos - a.pedidos || b.quantidade - a.quantidade || a.produto.localeCompare(b.produto),
      ultima: (a, b) => (b.ultimaVenda || '').localeCompare(a.ultimaVenda || '') || a.produto.localeCompare(b.produto),
      codigo: (a, b) => a.produto.localeCompare(b.produto),
      descricao: (a, b) => a.descricao.localeCompare(b.descricao) || a.produto.localeCompare(b.produto),
    };
    return l.sort(por[this.ordem]);
  }

  // ---------- desenho ----------
  private desenhar(): void {
    this.desenharKpis();
    this.desenharMsg();
    this.desenharTabela();
  }

  private desenharKpis(): void {
    const el = this.raiz.querySelector('#pr-kpis') as HTMLElement;
    if (!this.carregado) {
      el.innerHTML = '';
      return;
    }
    const vend = this.lista.filter((p) => p.pedidos > 0);
    const com = this.lista.filter((p) => p.volumes.length);
    const sem = vend.filter((p) => !p.volumes.length);
    const top = [...vend].sort((a, b) => b.pedidos - a.pedidos).slice(0, 20);
    const topSem = top.filter((p) => !p.volumes.length).length;
    const comHist = sem.filter((p) => p.historico).length;
    el.innerHTML = `
      <div class="kpi"><div class="r">Vendidos em ${this.meses} meses</div><div class="v">${nf(vend.length)}</div><div class="s">produtos diferentes nos pedidos</div></div>
      <div class="kpi"><div class="r">Com embalagem</div><div class="v">${nf(com.length)}</div><div class="s">cadastrados nesta aba</div></div>
      <div class="kpi ${topSem ? 'crit' : ''}"><div class="r">Sem embalagem</div><div class="v">${nf(sem.length)}</div><div class="s">${topSem} dos 20 mais vendidos</div></div>
      <div class="kpi"><div class="r">Com sugestão do histórico</div><div class="v">${nf(comHist)}</div><div class="s">dos sem embalagem têm peso nos pedidos</div></div>`;
  }

  private desenharMsg(): void {
    const el = this.raiz.querySelector('#pr-msg') as HTMLElement;
    if (this.erro) el.innerHTML = `<p class="erro"><b>Não foi possível consultar os produtos.</b> ${esc(this.erro)}</p>`;
    else if (this.resp && !this.resp.temCadastro)
      el.innerHTML = `<p class="aviso"><b>A tabela de embalagens (ZLV) ainda não foi criada neste ambiente.</b> Rode o U_LOGRELUPD, opção Tabelas. Até lá a lista aparece, mas não dá para gravar.</p>`;
    else if (this.aviso) el.innerHTML = `<p class="aviso">${esc(this.aviso)}</p>`;
    else el.innerHTML = '';
  }

  private desenharTabela(): void {
    const el = this.raiz.querySelector('#pr-tab') as HTMLElement;
    if (this.carregando && !this.carregado) {
      el.innerHTML = '<p class="muted">Consultando os produtos…</p>';
      return;
    }
    if (!this.carregado) {
      el.innerHTML = '';
      return;
    }
    const todos = this.filtrados();
    const l = todos.slice(0, this.limite);
    const linhas = l
      .map((p) => {
        const aberto = p.produto === this.aberto;
        const emb = p.volumes.length
          ? `${esc(cargaTxt(cargaDe(p.volumes, 1)))} <span class="muted">por unidade</span>`
          : '<span class="pill pr-sem">sem embalagem</span>';
        const h = p.historico;
        const hist = h ? `${esc(nf(h.pesoBrutoUnid, 1))} kg/un <span class="muted">· ${h.pedidos} ${h.pedidos === 1 ? 'pedido' : 'pedidos'}</span>` : '<span class="muted">—</span>';
        return `<tr data-pr-cod="${esc(p.produto)}" class="${aberto ? 'pr-aberto' : ''}">
          <td><button type="button" class="btn-txt" data-pr="abrir" aria-expanded="${aberto}">${p.volumes.length ? 'Editar' : 'Cadastrar'}</button></td>
          <td class="mono">${esc(p.produto)}</td>
          <td class="quebra">${esc(p.descricao)}${p.tipo ? ` <span class="muted">· ${esc(p.tipo)}</span>` : ''}</td>
          <td class="dir">${p.pedidos ? `${nf(p.pedidos)} <span class="muted">· ${esc(nf(p.quantidade, 2))} ${esc(p.um)}</span>` : '<span class="muted">sem venda no período</span>'}</td>
          <td>${esc(fmt(p.ultimaVenda))}</td>
          <td class="quebra">${emb}</td>
          <td class="dir">${p.pesoBruto ? `${esc(nf(p.pesoBruto, 3))} kg` : '<span class="muted">—</span>'}</td>
          <td class="dir">${hist}</td>
        </tr>${aberto ? `<tr class="pr-ed-tr"><td colspan="8">${this.editor(p)}</td></tr>` : ''}`;
      })
      .join('');
    const mais = todos.length > l.length ? `<div class="mais"><button type="button" class="btn" data-pr="mais">Mostrar mais (${nf(todos.length - l.length)})</button></div>` : '';
    el.innerHTML = `<p class="nota">${nf(todos.length)} ${todos.length === 1 ? 'produto' : 'produtos'}${todos.length !== this.lista.length ? ` de ${nf(this.lista.length)}` : ''}. Peso no cadastro = B1_PESBRU. Histórico = mediana do peso bruto por unidade nos pedidos de um produto só (últimos ${this.resp?.mesesHistorico || 24} meses).</p>
      <div class="tabela-wrap"><table class="pr-tab"><thead><tr><th></th><th>Produto</th><th>Descrição</th><th class="dir">Pedidos · quantidade</th><th>Última venda</th><th>Embalagem</th><th class="dir">Peso no cadastro</th><th class="dir">Histórico</th></tr></thead>
      <tbody>${linhas || `<tr class="sem-clique"><td colspan="8" class="muted">Nenhum produto com esses filtros.</td></tr>`}</tbody></table></div>${mais}`;
    if (this.aberto) this.desenharPrevia();
  }

  private editor(p: Produto): string {
    const h = p.historico;
    const vols = this.rascunho
      .map(
        (v, i) => `<fieldset class="pr-vol"><legend>Volume ${i + 1}</legend>
        <div class="pr-grade">
          <div class="campo pr-desc"><label for="pr-d-${i}">Descrição</label><input id="pr-d-${i}" data-k="descricao" data-i="${i}" maxlength="40" value="${esc(v.descricao)}" placeholder="Ex.: caixa do totem, base"></div>
          <div class="campo"><label for="pr-a-${i}">Altura (cm)</label><input id="pr-a-${i}" data-k="altura" data-i="${i}" inputmode="decimal" value="${esc(v.altura)}"></div>
          <div class="campo"><label for="pr-l-${i}">Largura (cm)</label><input id="pr-l-${i}" data-k="largura" data-i="${i}" inputmode="decimal" value="${esc(v.largura)}"></div>
          <div class="campo"><label for="pr-c-${i}">Comprimento (cm)</label><input id="pr-c-${i}" data-k="comprimento" data-i="${i}" inputmode="decimal" value="${esc(v.comprimento)}"></div>
          <div class="campo"><label for="pr-p-${i}">Peso bruto (kg)</label><input id="pr-p-${i}" data-k="peso" data-i="${i}" inputmode="decimal" value="${esc(v.peso)}"></div>
          <div class="campo"><label for="pr-u-${i}" title="Quantas unidades do produto vão neste volume. 1 = um volume para cada unidade.">Unid. por volume</label><input id="pr-u-${i}" data-k="unidades" data-i="${i}" inputmode="numeric" value="${esc(v.unidades)}"></div>
          <div class="campo"><label for="pr-e-${i}">Espécie</label><input id="pr-e-${i}" data-k="especie" data-i="${i}" maxlength="10" value="${esc(v.especie)}" placeholder="CAIXA"></div>
          <div class="campo pr-rem"><button type="button" class="btn-txt" data-pr="rem" data-i="${i}" aria-label="Remover o volume ${i + 1}">Remover</button></div>
        </div></fieldset>`,
      )
      .join('');
    const sug: string[] = [];
    if (h)
      sug.push(
        `Nos pedidos de um produto só (${h.pedidos} ${h.pedidos === 1 ? 'pedido' : 'pedidos'}), o peso bruto foi de <b>${esc(nf(h.pesoBrutoUnid, 2))} kg por unidade</b>${h.pedidosVolume ? `, com ${esc(nf(h.volumesUnid, 2))} ${h.volumesUnid === 1 ? 'volume' : 'volumes'} por unidade` : ''}${h.especie ? ` e espécie ${esc(h.especie)}` : ''}. <button type="button" class="btn-txt" data-pr="hist">Usar o histórico</button>`,
      );
    if (p.pesoBruto) sug.push(`Peso bruto no cadastro do produto (B1_PESBRU): <b>${esc(nf(p.pesoBruto, 3))} kg</b>. <button type="button" class="btn-txt" data-pr="b1">Usar este peso</button>`);
    const alt = p.alteradoEm ? `<p class="nota">Última alteração: ${esc(p.alteradoPor || '?')} em ${esc(fmt(p.alteradoEm))} ${esc(p.alteradoEm.slice(11, 16))}.</p>` : '';
    return `<div class="pr-ed" role="region" aria-label="Embalagem do produto ${esc(p.produto)}">
      ${sug.length ? `<div class="pr-sug">${sug.map((x) => `<p>${x}</p>`).join('')}<p class="nota">A sugestão preenche o peso, as unidades e a espécie; as medidas são sempre digitadas.</p></div>` : '<p class="nota">Sem peso no histórico nem no cadastro do produto: preencha pela embalagem.</p>'}
      <div class="pr-vols">${vols || '<p class="muted">Nenhum volume. Use "+ Volume" para começar.</p>'}</div>
      <div class="pr-acoes-vol">${this.rascunho.length < MAX_VOLS ? '<button type="button" class="btn" data-pr="add">+ Volume</button>' : ''}<span class="nota">Alguns modelos saem com a base em outro volume: um volume por embalagem.</span></div>
      <p class="pr-prev" id="pr-prev" aria-live="polite"></p>
      ${this.erroEd ? `<p class="erro">${esc(this.erroEd)}</p>` : ''}
      <div class="pr-acoes">
        <button type="button" class="btn pri" data-pr="salvar" ${this.salvando ? 'disabled' : ''}>${this.salvando ? 'Salvando…' : 'Salvar'}</button>
        <button type="button" class="btn" data-pr="cancelar" ${this.salvando ? 'disabled' : ''}>Cancelar</button>
        ${p.volumes.length ? `<button type="button" class="btn-txt pr-apagar" data-pr="apagar" ${this.salvando ? 'disabled' : ''}>Apagar a embalagem</button>` : ''}
      </div>
      ${alt}
    </div>`;
  }

  /** Volumes digitados que estao completos e validos (null se algum nao estiver) */
  private volumesValidos(): { vols: ProdVolume[]; erro: string } {
    const vols: ProdVolume[] = [];
    for (let i = 0; i < this.rascunho.length; i++) {
      const r = this.rascunho[i];
      const n = `Volume ${i + 1}`;
      const alt = numBr(r.altura);
      const lar = numBr(r.largura);
      const com = numBr(r.comprimento);
      const peso = numBr(r.peso);
      const uni = numBr(r.unidades);
      if (!(alt > 0 && lar > 0 && com > 0) || alt > 9999 || lar > 9999 || com > 9999) return { vols: [], erro: `${n}: preencha altura, largura e comprimento em cm.` };
      if (!(peso > 0) || peso > 99999) return { vols: [], erro: `${n}: preencha o peso bruto em kg.` };
      if (!(uni >= 1) || uni > 9999 || !Number.isInteger(uni)) return { vols: [], erro: `${n}: unidades por volume é um número inteiro, 1 ou mais.` };
      vols.push({
        descricao: r.descricao.trim() || `Volume ${i + 1}`,
        altura: Math.round(alt * 10) / 10,
        largura: Math.round(lar * 10) / 10,
        comprimento: Math.round(com * 10) / 10,
        peso: Math.round(peso * 1000) / 1000,
        unidades: uni,
        especie: r.especie.trim().toUpperCase(),
      });
    }
    return { vols, erro: '' };
  }

  private desenharPrevia(): void {
    const el = this.raiz.querySelector('#pr-prev') as HTMLElement | null;
    if (!el) return;
    if (!this.rascunho.length) {
      el.textContent = '';
      return;
    }
    const { vols, erro } = this.volumesValidos();
    if (erro) {
      el.innerHTML = `<span class="muted">Cálculo da carga: ${esc(erro)}</span>`;
      return;
    }
    el.innerHTML = `Carga calculada: <b>1 unidade</b> = ${esc(cargaTxt(cargaDe(vols, 1)))} · <b>10 unidades</b> = ${esc(cargaTxt(cargaDe(vols, 10)))}`;
  }

  // ---------- edicao ----------
  private sujo(): boolean {
    return JSON.stringify(this.rascunho) !== this.original;
  }

  private abrir(cod: string): void {
    if (cod === this.aberto) {
      if (this.sujo() && !confirm('Descartar a embalagem que não foi salva?')) return;
      this.fecharEditor();
      this.desenharTabela();
      return;
    }
    if (this.aberto && this.sujo() && !confirm('Descartar a embalagem que não foi salva?')) return;
    const p = this.lista.find((x) => x.produto === cod);
    if (!p) return;
    this.aberto = cod;
    this.rascunho = p.volumes.length ? p.volumes.map(deVolume) : [vazio()];
    // um volume vazio nao conta como alteracao
    this.original = JSON.stringify(p.volumes.length ? this.rascunho : [vazio()]);
    this.erroEd = '';
    this.aviso = '';
    this.desenharMsg();
    this.desenharTabela();
    (this.raiz.querySelector(`#pr-${p.volumes.length ? 'a' : 'd'}-0`) as HTMLInputElement | null)?.focus();
  }

  private fecharEditor(): void {
    this.aberto = '';
    this.rascunho = [];
    this.original = '';
    this.erroEd = '';
  }

  /** Preenche com a sugestao: o historico (peso e volumes por unidade) ou o B1_PESBRU */
  private sugerir(origem: 'hist' | 'b1'): void {
    const p = this.lista.find((x) => x.produto === this.aberto);
    if (!p) return;
    const novos: Rascunho[] = [];
    const h = p.historico;
    if (origem === 'hist' && h) {
      const vu = h.pedidosVolume ? h.volumesUnid : 0;
      if (vu >= 1.5) {
        // mais de um volume por unidade (ex.: totem + base): divide o peso
        const k = Math.min(MAX_VOLS, Math.round(vu));
        for (let i = 0; i < k; i++) novos.push({ ...vazio(), peso: nfe(h.pesoBrutoUnid / k, 3), especie: h.especie });
      } else if (vu > 0 && vu < 0.75) {
        // varias unidades por volume (itens pequenos)
        const u = Math.max(1, Math.round(1 / vu));
        novos.push({ ...vazio(), peso: nfe(h.pesoBrutoUnid * u, 3), unidades: String(u), especie: h.especie });
      } else novos.push({ ...vazio(), peso: nfe(h.pesoBrutoUnid, 3), especie: h.especie });
    } else if (origem === 'b1' && p.pesoBruto) novos.push({ ...vazio(), peso: nfe(p.pesoBruto, 3) });
    else return;
    // as medidas e descricoes ja digitadas ficam
    this.rascunho = novos.map((n, i) => {
      const a = this.rascunho[i];
      return a ? { ...n, descricao: a.descricao, altura: a.altura, largura: a.largura, comprimento: a.comprimento, especie: n.especie || a.especie } : n;
    });
    this.desenharTabela();
  }

  private async salvar(apagar = false): Promise<void> {
    const p = this.lista.find((x) => x.produto === this.aberto);
    if (!p || this.salvando) return;
    let vols: ProdVolume[] = [];
    if (apagar) {
      if (!confirm(`Apagar a embalagem do produto ${p.produto}? A cotação deixa de calcular a carga dele.`)) return;
    } else {
      const v = this.volumesValidos();
      if (!this.rascunho.length) v.erro = 'Inclua pelo menos um volume (ou use "Apagar a embalagem").';
      if (v.erro) {
        this.erroEd = v.erro;
        this.desenharTabela();
        return;
      }
      vols = v.vols;
    }
    this.salvando = true;
    this.erroEd = '';
    this.desenharTabela();
    try {
      const r = await this.api.salvar(p.produto, vols);
      p.volumes = r.volumes || [];
      p.alteradoPor = r.alteradoPor || '';
      p.alteradoEm = r.alteradoEm || '';
      this.salvando = false;
      this.fecharEditor();
      this.aviso = apagar ? `Embalagem do produto ${p.produto} apagada.` : `Embalagem do produto ${p.produto} gravada: ${cargaTxt(cargaDe(p.volumes, 1))} por unidade.`;
      this.desenhar();
    } catch (e) {
      this.salvando = false;
      this.erroEd = this.api.mensagemErro(e);
      this.desenharTabela();
    }
  }

  // ---------- importacao por planilha (06/12/2026) ----------
  private abrirImp(): void {
    if (!this.carregado) {
      this.aviso = 'Espere a lista de produtos carregar para importar.';
      this.desenharMsg();
      return;
    }
    if (this.resp && !this.resp.temCadastro) {
      this.aviso = 'A tabela de embalagens (ZLV) ainda não existe neste ambiente: não dá para importar.';
      this.desenharMsg();
      return;
    }
    if (this.aberto) {
      if (this.sujo() && !confirm('Descartar a embalagem que não foi salva?')) return;
      this.fecharEditor();
      this.desenharTabela();
    }
    this.imp = { etapa: 'colar', texto: '', erro: '', leitura: null, ver: 'todos', feitos: 0 };
    this.desenharImp();
    (this.raiz.querySelector('#pr-imp-texto') as HTMLTextAreaElement | null)?.focus();
  }

  private fecharImp(): void {
    if (!this.imp || this.imp.etapa === 'gravando') return;
    this.imp = null;
    this.desenharImp();
  }

  private lerImp(): void {
    const imp = this.imp;
    if (!imp) return;
    const r = lerImportacao(imp.texto, this.lista);
    if (r.erro) imp.erro = r.erro;
    else if (!r.prods.length) imp.erro = 'Nenhuma linha com produto.';
    else {
      imp.erro = '';
      imp.leitura = r;
      imp.etapa = 'previa';
      imp.ver = 'todos';
    }
    this.desenharImp();
  }

  private async gravarImp(): Promise<void> {
    const imp = this.imp;
    if (!imp?.leitura || imp.etapa !== 'previa') return;
    const alvo = imp.leitura.prods.filter((p) => p.st === 'novo' || p.st === 'troca');
    if (!alvo.length) return;
    imp.etapa = 'gravando';
    imp.feitos = 0;
    this.desenharImp();
    let recarregar = false;
    for (const p of alvo) {
      try {
        const g = await this.api.salvar(p.produto, p.vols);
        p.res = 'ok';
        const l = this.lista.find((x) => x.produto === p.produto);
        if (l) {
          l.volumes = g.volumes || [];
          l.alteradoPor = g.alteradoPor || '';
          l.alteradoEm = g.alteradoEm || '';
        } else recarregar = true;
      } catch (e) {
        p.res = 'falha';
        p.msg = this.api.mensagemErro(e);
      }
      imp.feitos++;
      this.desenharImp();
    }
    imp.etapa = 'fim';
    const ok = alvo.filter((p) => p.res === 'ok').length;
    this.aviso = `Importação: ${ok} ${ok === 1 ? 'embalagem gravada' : 'embalagens gravadas'}${ok < alvo.length ? `, ${alvo.length - ok} com falha` : ''}.`;
    this.desenhar();
    this.desenharImp();
    if (recarregar) void this.carregar();
  }

  private desenharImp(): void {
    const el = this.raiz.querySelector('#pr-imp') as HTMLElement;
    const imp = this.imp;
    const rolagem = (el.querySelector('.imp-lista') as HTMLElement | null)?.scrollTop || 0;
    if (!imp) {
      el.innerHTML = '';
      return;
    }
    let corpo = '';
    let rodape = '';
    let sub = 'Cole as linhas do Excel ou escolha um CSV. Nada é gravado antes da sua confirmação.';
    if (imp.etapa === 'colar') {
      corpo = `<div class="pilha">
        <label class="campo"><span class="rot-imp">Linhas da planilha (com a linha de títulos)</span>
        <textarea id="pr-imp-texto" class="imp-texto" spellcheck="false" placeholder="Selecione as células no Excel (com os títulos), copie e cole aqui.">${esc(imp.texto)}</textarea></label>
        <div class="acoes"><label class="btn">Escolher arquivo CSV<input type="file" accept=".csv,.txt" data-pr-arq hidden></label>
          <button type="button" class="btn-txt" data-pr="imp-modelo">Baixar modelo (produtos sem embalagem)</button>
          <button type="button" class="btn-txt" data-pr="imp-cad">Baixar as embalagens cadastradas</button></div>
        ${imp.erro ? `<p class="erro">${esc(imp.erro)}</p>` : ''}
        <p class="nota"><b>Uma linha por volume.</b> Produto que sai com a base em outro volume: duas linhas com o mesmo código. Colunas reconhecidas pelo título: ${Object.values(TITULO)
          .map((t) => esc(t))
          .join(', ')} (Produto, altura, largura, comprimento e peso são obrigatórios; sem unidades = 1). Medidas em cm e peso em kg, como 1.234,56 ou 1234.56.</p>
        <p class="nota">A embalagem de cada produto da planilha é <b>trocada</b> pela da planilha. Produto que não está na planilha não muda, e linha sem medidas é ignorada: a importação nunca apaga embalagem.</p></div>`;
      rodape = `<button type="button" class="btn" data-pr="imp-fechar">Cancelar</button><button type="button" class="btn pri" data-pr="imp-ler">Ver prévia</button>`;
    } else {
      const ps = imp.leitura?.prods || [];
      const gravar = ps.filter((p) => p.st === 'novo' || p.st === 'troca');
      const erro = ps.filter((p) => p.st === 'erro');
      const igual = ps.filter((p) => p.st === 'igual' || p.st === 'vazio');
      const gravados = ps.filter((p) => p.res === 'ok').length;
      const falhas = ps.filter((p) => p.res === 'falha').length;
      const vis = ps.filter((p) =>
        imp.ver === 'todos' ? true : imp.ver === 'gravar' ? (p.st === 'novo' || p.st === 'troca') && p.res !== 'falha' : p.st === 'erro' || p.res === 'falha',
      );
      const pill = (p: ProdImp) =>
        p.res === 'ok'
          ? '<span class="pill noprazo">Gravado</span>'
          : p.res === 'falha'
            ? '<span class="pill atrasado">Falhou</span>'
            : p.st === 'novo'
              ? `<span class="pill mat">${imp.etapa === 'previa' ? 'Novo' : 'Na fila'}</span>`
              : p.st === 'troca'
                ? `<span class="pill vence">${imp.etapa === 'previa' ? 'Troca a embalagem' : 'Na fila'}</span>`
                : p.st === 'erro'
                  ? '<span class="pill atrasado">Com erro</span>'
                  : `<span class="pill semprev">${p.st === 'igual' ? 'Sem alteração' : 'Sem medidas'}</span>`;
      const det = (p: ProdImp) =>
        [
          ...p.erros.map((x) => `<li class="erro">${esc(x)}</li>`),
          ...(p.msg ? [`<li class="erro">${esc(p.msg)}</li>`] : []),
          ...(p.st === 'erro' || p.st === 'vazio' ? [] : p.vols.map((v, i) => `<li>${esc(p.vols.length > 1 ? `${v.descricao || `Volume ${i + 1}`}: ` : '')}${esc(volTxt(v))}</li>`)),
          ...(p.st === 'troca' ? [`<li class="muted">Hoje: ${p.atual.map((v) => esc(volTxt(v))).join(' + ')}</li>`] : []),
          ...p.avisos.map((x) => `<li class="aviso-i">${esc(x)}</li>`),
        ].join('');
      const chip = (k: Imp['ver'], t: string, n: number) => `<button type="button" class="chip" data-pr="imp-ver" data-ver="${k}" aria-pressed="${imp.ver === k}">${t}<span class="n">${nf(n)}</span></button>`;
      if (imp.etapa === 'previa')
        sub = `${nf(gravar.length)} ${gravar.length === 1 ? 'produto para gravar' : 'produtos para gravar'} · ${nf(igual.length)} sem alteração · ${nf(erro.length)} com erro (ficam de fora).`;
      else if (imp.etapa === 'gravando') sub = `Gravando ${nf(imp.feitos)} de ${nf(gravar.length)}… não feche esta janela.`;
      else sub = `${nf(gravados)} ${gravados === 1 ? 'gravado' : 'gravados'}${falhas ? ` · ${nf(falhas)} ${falhas === 1 ? 'falhou' : 'falharam'}` : ''}${erro.length ? ` · ${nf(erro.length)} com erro na planilha` : ''}.`;
      corpo = `<div class="pilha"><div class="chips">${chip('todos', 'Todos', ps.length)}${chip('gravar', 'Para gravar', gravar.length - falhas)}${chip('problema', 'Com problema', erro.length + falhas)}</div>
        <div class="tabela-wrap imp-lista"><table class="imp-tab"><thead><tr><th>Linha</th><th>Produto</th><th>Situação</th><th>Volumes / problema</th></tr></thead><tbody>${
          vis
            .slice(0, 1000)
            .map(
              (p) =>
                `<tr class="sem-clique"><td class="num">${esc(p.linhas.join(', '))}</td><td><span class="mono">${esc(p.produto || '–')}</span>${p.descricao ? `<br><span class="muted">${esc(p.descricao)}</span>` : ''}</td><td>${pill(p)}</td><td class="quebra"><ul class="imp-det">${det(p)}</ul></td></tr>`,
            )
            .join('') || '<tr class="sem-clique"><td colspan="4" class="muted">Nenhum produto.</td></tr>'
        }</tbody></table></div></div>`;
      if (imp.etapa === 'previa')
        rodape = `<button type="button" class="btn-txt" data-pr="imp-baixar">Baixar prévia (CSV)</button><button type="button" class="btn" data-pr="imp-voltar">Voltar</button><button type="button" class="btn pri" data-pr="imp-gravar" ${gravar.length ? '' : 'disabled'}>Gravar ${nf(gravar.length)} ${gravar.length === 1 ? 'produto' : 'produtos'}</button>`;
      else if (imp.etapa === 'gravando') rodape = `<button type="button" class="btn pri" disabled>Gravando ${nf(imp.feitos)} de ${nf(gravar.length)}…</button>`;
      else rodape = `<button type="button" class="btn-txt" data-pr="imp-baixar">Baixar resultado (CSV)</button><button type="button" class="btn pri" data-pr="imp-fechar">Fechar</button>`;
    }
    el.innerHTML = `<div class="fundo fundo-modal" data-pr="imp-fechar"></div><div class="modal largo imp" role="dialog" aria-modal="true" aria-label="Importar embalagens"><header><h2>Importar embalagens por planilha</h2><p>${esc(sub)}</p></header><div class="corpo">${corpo}</div><footer>${rodape}</footer></div>`;
    const lista = el.querySelector('.imp-lista') as HTMLElement | null;
    if (lista && rolagem) lista.scrollTop = rolagem;
  }

  /** Cliques da janela de importacao (true = tratado) */
  private cliqueImp(acao: string, b: HTMLElement): boolean {
    const imp = this.imp;
    const hoje = new Date().toISOString().slice(0, 10);
    if (acao === 'imp') this.abrirImp();
    else if (!imp) return false;
    else if (acao === 'imp-fechar') this.fecharImp();
    else if (acao === 'imp-ler') this.lerImp();
    else if (acao === 'imp-voltar') {
      imp.etapa = 'colar';
      imp.leitura = null;
      this.desenharImp();
    } else if (acao === 'imp-gravar') void this.gravarImp();
    else if (acao === 'imp-ver') {
      imp.ver = (b.dataset['ver'] as Imp['ver']) || 'todos';
      this.desenharImp();
    } else if (acao === 'imp-modelo') baixar(`embalagens-modelo-${hoje}.csv`, csvModelo(this.lista));
    else if (acao === 'imp-cad') baixar(`embalagens-cadastradas-${hoje}.csv`, csvCadastradas(this.lista));
    else if (acao === 'imp-baixar') baixar(`embalagens-${imp.etapa === 'previa' ? 'previa' : 'resultado'}-${hoje}.csv`, csvResultado(imp.leitura?.prods || []));
    else return false;
    return true;
  }

  private ligar(): void {
    this.raiz.addEventListener('click', (ev) => {
      const t = ev.target as HTMLElement;
      const b = t.closest('[data-pr]') as HTMLElement | null;
      const acao = b?.dataset['pr'];
      if (acao && b && acao.startsWith('imp') && this.cliqueImp(acao, b)) return;
      if (t.closest('#pr-imp')) return;
      if (acao === 'atualizar') {
        if (this.ocupado() && !confirm('Descartar a embalagem que não foi salva?')) return;
        this.fecharEditor();
        this.aviso = '';
        void this.carregar();
        return;
      }
      if (acao === 'mais') {
        this.limite += LIMITE;
        this.desenharTabela();
        return;
      }
      if (acao === 'add') {
        this.rascunho.push(vazio());
        this.desenharTabela();
        (this.raiz.querySelector(`#pr-d-${this.rascunho.length - 1}`) as HTMLInputElement | null)?.focus();
        return;
      }
      if (acao === 'rem') {
        this.rascunho.splice(Number(b?.dataset['i']), 1);
        this.desenharTabela();
        return;
      }
      if (acao === 'hist' || acao === 'b1') return this.sugerir(acao);
      if (acao === 'salvar') return void this.salvar();
      if (acao === 'apagar') return void this.salvar(true);
      if (acao === 'cancelar') {
        if (this.sujo() && !confirm('Descartar a embalagem que não foi salva?')) return;
        this.fecharEditor();
        this.desenharTabela();
        return;
      }
      // clique na linha (fora do editor) abre ou fecha
      if (t.closest('.pr-ed-tr')) return;
      const tr = t.closest('tr[data-pr-cod]') as HTMLElement | null;
      if (tr) this.abrir(tr.dataset['prCod'] || '');
    });
    this.raiz.addEventListener('input', (ev) => {
      const t = ev.target as HTMLInputElement;
      if (t.id === 'pr-imp-texto' && this.imp) {
        this.imp.texto = t.value;
        return;
      }
      if (t.id === 'pr-busca') {
        clearTimeout(this.tBusca);
        this.tBusca = window.setTimeout(() => {
          this.busca = t.value;
          this.limite = LIMITE;
          this.desenharTabela();
        }, 200);
        return;
      }
      const k = t.dataset['k'] as keyof Rascunho | undefined;
      const i = Number(t.dataset['i']);
      if (k && this.rascunho[i]) {
        this.rascunho[i][k] = t.value;
        this.desenharPrevia();
      }
    });
    this.raiz.addEventListener('change', (ev) => {
      const t = ev.target as HTMLSelectElement;
      const arq = (ev.target as HTMLInputElement).files?.[0];
      if ((ev.target as HTMLElement).hasAttribute('data-pr-arq') && arq && this.imp) {
        void lerArquivo(arq).then((txt) => {
          if (!this.imp) return;
          this.imp.texto = txt;
          this.imp.erro = '';
          this.lerImp();
        });
        return;
      }
      if (t.id === 'pr-sit') {
        this.situacao = t.value as Situacao;
        this.limite = LIMITE;
        this.desenharTabela();
      } else if (t.id === 'pr-ord') {
        this.ordem = t.value as Ordem;
        this.desenharTabela();
      } else if (t.id === 'pr-meses') {
        if (this.ocupado() && !confirm('Descartar a embalagem que não foi salva?')) {
          t.value = String(this.meses);
          return;
        }
        this.meses = Number(t.value) || 12;
        this.fecharEditor();
        void this.carregar();
      }
    });
    // Enter num campo do volume salva
    this.raiz.addEventListener('keydown', (ev) => {
      const t = ev.target as HTMLElement;
      if ((ev as KeyboardEvent).key === 'Escape' && this.imp) {
        ev.stopPropagation();
        this.fecharImp();
        return;
      }
      if ((ev as KeyboardEvent).key === 'Enter' && t.dataset['k']) {
        ev.preventDefault();
        void this.salvar();
      }
    });
  }
}
