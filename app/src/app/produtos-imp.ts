import { ProdVolume, Produto } from './log.service';
import { celulaCsv, lerTabela, numBR } from './importar';

// Embalagens em massa (06/12/2026, pedido do usuario): colar do Excel ou CSV,
// uma linha por volume (produto com base em outro volume = 2 linhas com o
// mesmo codigo). Aqui so a leitura, a conferencia e o modelo; a gravacao e o
// mesmo POST /logistica/produtos do editor, um produto por vez (produtos.ts).
// Regras iguais as do editor (volumesValidos): medidas 0,1 a 9999 cm, peso
// maior que 0, unidades inteiras 1 a 9999. Linha sem medidas e ignorada: a
// importacao nunca apaga embalagem.

export type CampoImp = 'produto' | 'descricao' | 'altura' | 'largura' | 'comprimento' | 'peso' | 'unidades' | 'especie';

/** Titulos do modelo (e nomes nas mensagens) */
export const TITULO: Record<CampoImp, string> = {
  produto: 'Produto',
  descricao: 'Volume',
  altura: 'Altura (cm)',
  largura: 'Largura (cm)',
  comprimento: 'Comprimento (cm)',
  peso: 'Peso bruto (kg)',
  unidades: 'Unidades por volume',
  especie: 'Espécie',
};
const OBRIGATORIAS: CampoImp[] = ['produto', 'altura', 'largura', 'comprimento', 'peso'];
export const MAX_VOLS_IMP = 9;
const MAX_DESC = 40;
const MAX_ESP = 10;

export interface ProdImp {
  produto: string;
  descricao: string;
  /** linhas da planilha (1 = titulos) */
  linhas: number[];
  vols: ProdVolume[];
  atual: ProdVolume[];
  st: 'novo' | 'troca' | 'igual' | 'vazio' | 'erro';
  erros: string[];
  avisos: string[];
  /** nao esta na lista da aba (vendidos no periodo + cadastrados): a API confere no cadastro */
  foraLista: boolean;
  res?: 'ok' | 'falha';
  msg?: string;
}

export interface LeituraImp {
  erro: string;
  /** titulo de cada coluna e o campo reconhecido ('' = ignorada) */
  colunas: [string, CampoImp | ''][];
  prods: ProdImp[];
}

const norm = (s: string) =>
  String(s ?? '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();

/** Titulo -> campo. "Descricao do produto" e ignorada (o modelo traz so para leitura) */
export function colunasImp(cab: string[]): (CampoImp | '')[] {
  const usados = new Set<CampoImp>();
  return cab.map((c) => {
    const n = norm(c);
    let d: CampoImp | 'ignorar' | '' = '';
    if (/\bdescr/.test(n) && /\bprod/.test(n)) d = 'ignorar';
    else if (/\bunid|\bqtd|\bquant/.test(n)) d = 'unidades';
    else if (/\balt/.test(n)) d = 'altura';
    else if (/\blarg/.test(n)) d = 'largura';
    else if (/\bcompr|\bprofund/.test(n)) d = 'comprimento';
    else if (/\bpeso/.test(n)) d = 'peso';
    else if (/\besp/.test(n)) d = 'especie';
    else if (/\bprod|\bcodigo|^cod\b|\bsku/.test(n)) d = 'produto';
    else if (/\bdescr|\bvolume|\bembalagem|\bcaixa/.test(n)) d = 'descricao';
    if (!d || d === 'ignorar' || usados.has(d)) return '';
    usados.add(d);
    return d;
  });
}

const r1 = (x: number) => Math.round(x * 10) / 10;
const r3 = (x: number) => Math.round(x * 1000) / 1000;
/** forma comparavel de um volume (a mesma que a gravacao manda) */
const chave = (v: ProdVolume, i: number) =>
  JSON.stringify([
    (v.descricao || '').trim() || `Volume ${i + 1}`,
    r1(v.altura),
    r1(v.largura),
    r1(v.comprimento),
    r3(v.peso),
    v.unidades || 1,
    (v.especie || '').trim().toUpperCase(),
  ]);
const iguais = (a: ProdVolume[], b: ProdVolume[]) => a.length === b.length && a.every((v, i) => chave(v, i) === chave(b[i], i));

/** Codigo digitado -> codigo da lista. O Excel tira os zeros a esquerda de codigo so com numeros */
function acharProduto(cod: string, lista: Produto[]): { cod: string; p?: Produto; aviso: string } {
  const p = lista.find((x) => x.produto.toUpperCase() === cod);
  if (p) return { cod: p.produto, p, aviso: '' };
  if (/^\d+$/.test(cod)) {
    const sem = cod.replace(/^0+/, '');
    const c = lista.filter((x) => /^\d+$/.test(x.produto) && x.produto.replace(/^0+/, '') === sem);
    if (c.length === 1) return { cod: c[0].produto, p: c[0], aviso: `Código ${cod} lido como ${c[0].produto} (o Excel tira os zeros à esquerda).` };
  }
  return { cod, aviso: '' };
}

/** Texto colado ou CSV -> produtos com os volumes conferidos */
export function lerImportacao(texto: string, lista: Produto[]): LeituraImp {
  const tab = lerTabela(texto);
  if (tab.length < 2) return { erro: 'Cole a linha de títulos e pelo menos uma linha de dados.', colunas: [], prods: [] };
  const cab = tab[0];
  const cols = colunasImp(cab);
  const colunas = cab.map((c, i) => [c, cols[i]] as [string, CampoImp | '']);
  const faltam = OBRIGATORIAS.filter((c) => !cols.includes(c));
  if (faltam.length)
    return {
      erro: `A 1ª linha precisa ter os títulos. Faltam as colunas: ${faltam.map((c) => TITULO[c]).join(', ')}.`,
      colunas,
      prods: [],
    };
  const idx = (c: CampoImp) => cols.indexOf(c);
  const por = new Map<string, ProdImp>();
  const ordem: ProdImp[] = [];
  /** volumes de cada produto, com a linha de origem, antes da conferencia final */
  const brutos = new Map<ProdImp, { n: number; vol: ProdVolume | null; vazia: boolean }[]>();
  for (let i = 1; i < tab.length; i++) {
    const lin = tab[i];
    const n = i + 1;
    const cel = (c: CampoImp) => (idx(c) >= 0 ? String(lin[idx(c)] ?? '').trim() : '');
    const codTxt = cel('produto').toUpperCase();
    const medidas = (['altura', 'largura', 'comprimento', 'peso'] as CampoImp[]).map(cel);
    const vazia = medidas.every((x) => !x);
    if (!codTxt) {
      if (vazia && !cel('descricao')) continue;
      const p: ProdImp = { produto: '', descricao: '', linhas: [n], vols: [], atual: [], st: 'erro', erros: [`Linha ${n}: falta o código do produto.`], avisos: [], foraLista: false };
      ordem.push(p);
      continue;
    }
    const a = acharProduto(codTxt, lista);
    let p = por.get(a.cod);
    if (!p) {
      p = { produto: a.cod, descricao: a.p?.descricao || '', linhas: [], vols: [], atual: a.p?.volumes || [], st: 'novo', erros: [], avisos: [], foraLista: !a.p };
      if (a.aviso) p.avisos.push(a.aviso);
      por.set(a.cod, p);
      ordem.push(p);
      brutos.set(p, []);
    }
    p.linhas.push(n);
    if (vazia) {
      brutos.get(p)!.push({ n, vol: null, vazia: true });
      continue;
    }
    const erros: string[] = [];
    const num = (c: CampoImp, min: number, max: number, casas: (x: number) => number) => {
      const t = cel(c);
      const v = numBR(t);
      if (!t) erros.push(`Linha ${n}: falta ${TITULO[c].toLowerCase()}.`);
      else if (Number.isNaN(v)) erros.push(`Linha ${n}: ${TITULO[c].toLowerCase()} "${t}" não é um número.`);
      else if (!(v >= min && v <= max)) erros.push(`Linha ${n}: ${TITULO[c].toLowerCase()} "${t}" fora da faixa (${String(min).replace('.', ',')} a ${max}).`);
      return casas(v);
    };
    const altura = num('altura', 0.1, 9999, r1);
    const largura = num('largura', 0.1, 9999, r1);
    const comprimento = num('comprimento', 0.1, 9999, r1);
    const peso = num('peso', 0.001, 99999, r3);
    const uTxt = cel('unidades');
    const unidades = uTxt ? numBR(uTxt) : 1;
    if (!(Number.isInteger(unidades) && unidades >= 1 && unidades <= 9999)) erros.push(`Linha ${n}: unidades por volume "${uTxt}" tem de ser um número inteiro de 1 a 9999.`);
    const especie = cel('especie').toUpperCase();
    if (especie.length > MAX_ESP) erros.push(`Linha ${n}: espécie "${especie}" com mais de ${MAX_ESP} letras.`);
    let descricao = cel('descricao');
    if (descricao.length > MAX_DESC) {
      p.avisos.push(`Linha ${n}: descrição do volume cortada em ${MAX_DESC} letras.`);
      descricao = descricao.slice(0, MAX_DESC);
    }
    p.erros.push(...erros);
    brutos.get(p)!.push({ n, vazia: false, vol: erros.length ? null : { descricao, altura, largura, comprimento, peso, unidades, especie } });
  }
  for (const p of ordem) {
    const b = brutos.get(p);
    if (!b) continue;
    const cheias = b.filter((x) => !x.vazia);
    for (const x of b) if (x.vazia && cheias.length) p.avisos.push(`Linha ${x.n} sem medidas: ignorada.`);
    p.vols = cheias.filter((x) => x.vol).map((x, i) => ({ ...(x.vol as ProdVolume), descricao: (x.vol as ProdVolume).descricao || `Volume ${i + 1}` }));
    if (cheias.length > MAX_VOLS_IMP) p.erros.push(`${cheias.length} volumes: o máximo é ${MAX_VOLS_IMP} por produto.`);
    if (p.foraLista) p.avisos.push('Fora da lista desta aba (sem venda no período): a gravação confere se o código existe no cadastro.');
    if (p.erros.length) p.st = 'erro';
    else if (!cheias.length) {
      p.st = 'vazio';
      p.avisos.push(p.atual.length ? 'Sem medidas: a embalagem cadastrada fica como está.' : 'Sem medidas: nada a gravar.');
    } else if (!p.atual.length) p.st = 'novo';
    else p.st = iguais(p.vols, p.atual) ? 'igual' : 'troca';
  }
  return { erro: '', colunas, prods: ordem };
}

const nf = (x: number, casas: number) => x.toLocaleString('pt-BR', { minimumFractionDigits: 0, maximumFractionDigits: casas });
/** "66 × 54 × 38 cm · 15 kg · 1 un./vol. · CAIXA" */
export const volTxt = (v: ProdVolume) =>
  `${nf(v.altura, 1)} × ${nf(v.largura, 1)} × ${nf(v.comprimento, 1)} cm · ${nf(v.peso, 3)} kg · ${v.unidades || 1} un./vol.${v.especie ? ` · ${v.especie}` : ''}`;

const CAB_MODELO = ['Produto', 'Descrição do produto', TITULO.descricao, TITULO.altura, TITULO.largura, TITULO.comprimento, TITULO.peso, TITULO.unidades, TITULO.especie];

/** Modelo para preencher: os produtos vendidos sem embalagem (mais vendidos primeiro), uma linha cada */
export function csvModelo(lista: Produto[]): string {
  const l = lista.filter((p) => p.pedidos > 0 && !p.volumes.length).sort((a, b) => b.pedidos - a.pedidos || a.produto.localeCompare(b.produto));
  return [CAB_MODELO, ...l.map((p) => [p.produto, p.descricao, '', '', '', '', '', '1', ''])].map((r) => r.map((c) => celulaCsv(c)).join(';')).join('\r\n');
}

/** As embalagens cadastradas, uma linha por volume, no formato da importacao (para corrigir e subir de volta) */
export function csvCadastradas(lista: Produto[]): string {
  const linhas: (string | number)[][] = [];
  for (const p of [...lista].filter((x) => x.volumes.length).sort((a, b) => a.produto.localeCompare(b.produto)))
    for (const v of p.volumes) linhas.push([p.produto, p.descricao, v.descricao, v.altura, v.largura, v.comprimento, v.peso, v.unidades || 1, v.especie || '']);
  return [CAB_MODELO, ...linhas].map((r) => r.map((c) => celulaCsv(c)).join(';')).join('\r\n');
}

const ST_TXT: Record<ProdImp['st'], string> = { novo: 'Novo', troca: 'Troca a embalagem', igual: 'Sem alteração', vazio: 'Sem medidas', erro: 'Com erro' };

/** Previa ou resultado em CSV */
export function csvResultado(prods: ProdImp[]): string {
  const cab = ['Linhas', 'Produto', 'Descrição', 'Situação', 'Resultado', 'Volumes', 'Problemas e avisos'];
  const linhas = prods.map((p) => [
    p.linhas.join(', '),
    p.produto,
    p.descricao,
    ST_TXT[p.st],
    p.res === 'ok' ? 'Gravado' : p.res === 'falha' ? `Falhou: ${p.msg || ''}` : '',
    p.vols.map(volTxt).join(' | '),
    [...p.erros, ...p.avisos].join(' | '),
  ]);
  return [cab, ...linhas].map((r) => r.map((c) => celulaCsv(c)).join(';')).join('\r\n');
}
