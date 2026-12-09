# LOGREL — Logística (pedidos de entrega)

Tela PO UI dentro do Protheus para a logística acompanhar e editar os pedidos de entrega. Criada em 13/11/2026 no molde do PCPREL (`PO-UI-Protheus-main`).

| Parte | Arquivo | Vai para o RPO |
|---|---|---|
| API | `API/RESTLOGREL.tlpp` (`getVsLogPedidos`, `putVsLogPedido`, `postVsLogBusca`, `postVsLogCusto`, `getVsLogHistorico`, `getVsLogRevDiag`, `postVsLogEnvio`, `getVsLogRastreio`, `getVsLogRastJamef`, `getVsLogCotPedido`, `postVsLogCotJamef`, `getVsLogPrevCidades`, `getVsLogPrevDestino`, `getVsLogPrevJamef`, `getVsLogProdutos`, `postVsLogProduto`, `postVsLogJmVerif`, `postVsLogJmEntrega`), versão `LG_VERSAO` = `2026-12-08a` | sim |
| Job | `JOB/JAMEFENT.prw` (`U_JAMEFENT`, Schedule na produção; `U_JAMEFENL`/`U_JAMEFENI` chamadas pela API): consulta as entregas na Jamef e grava a linha `JMENT` na ZLH (desde 06/12/2026) | sim |
| Tabelas | `COMPAT/LOGRELUPD.prw` (`U_LOGRELUPD`): campos `C5_Z*` (Exportar/Importar) e, desde 19/11/2026, as tabelas ZLC/ZLH (opção Tabelas + carga inicial); depois ZLE (25/11) e ZLV (embalagens dos produtos, 04/12) | sim |
| Menu | `LOGRELAPP/LOGRELAPP.PRW` (`U_LOGRELAPP` → `FwCallApp("logrel")`) | sim |
| Tela | `app/` (Angular 21, PO UI 21.36, `@totvs/protheus-lib-core` 21.1.4) → `app/dist/<ambiente>/logrel.app` | sim (recurso) |
| Acesso | só o menu (`U_LOGRELAPP`). O `U_VSAPIACE` saiu da API em 18/11/2026 (`2026-11-18a`) | não |
| Planilha | `planilha/Codigo.gs` (Apps Script colado na planilha Google; a versão viva é a do Apps Script) | não |

Cada pasta de patch (`API/`, `LOGRELAPP/`, `app/dist/homologacao/`, `app/dist/producao/`) tem só o arquivo que vai para o RPO. Não criar outros arquivos nelas.

## Estações e Git (ler antes de mexer)

Decisão do usuário em 17/11/2026: o repositório `itsRomuloGarcia/LOGREL-POUI` é a **única fonte**. As duas estações trabalham num clone dele, e a sincronização é só pelo Git, igual ao RX Pedidos.

| Estação | Pasta |
|---|---|
| Trabalho | `C:\totvs\LOGREL-POUI` (clone desde 17/11/2026; a cópia de zip `LOGREL-POUI-main` foi apagada) |
| Casa | `C:\Users\Trabalho\Documents\Videosoft\LOGREL-POUI` (clone desde 18/11/2026; a cópia `LOGREL-main` sem `.git` foi conferida e apagada) |

**Sempre, nas duas estações:**
- Antes de mexer, rodar `git pull`.
- Depois de cada atualização (fonte, pacote `logrel.app`, CLAUDE.md, README), fazer commit e push no `origin/main` **na hora, sem pedir confirmação**. No fim, avisar o hash do commit.
- Não enviar mais arquivos pela página do GitHub ("Add files via upload"). Foi isso que deixou as estações desencontradas até 16/11.
- Nunca commitar credenciais (`.env`, `servers.json`, tokens, senhas). Também ficam fora do Git `Planilhas/` (dados reais da base), `node_modules/`, `.angular/` e `*.ptm`. A lista está no `.gitignore`.
- Os arquivos vieram do upload com CRLF. Não normalizar o fim de linha do repositório inteiro, porque isso gera um diff enorme sem mudança real.

**Migração na casa (feita em 18/11/2026; mantida como referência):**
1. Procurar a cópia antiga do LOGREL em `Documents\Videosoft` ou no lugar de onde foram feitos os uploads. Ela é uma pasta **sem `.git`**, por exemplo `LOGREL-POUI-main`.
2. Clonar o repositório em `Documents\Videosoft\LOGREL-POUI`. Se a pasta já existir com `.git`, só rodar `git pull`.
3. Comparar a cópia antiga com o clone, arquivo por arquivo:
   - ignorar a diferença de fim de linha (CRLF × LF);
   - ignorar `node_modules`, `.angular` e `app/dist/app`;
   - conferir a `LG_VERSAO` do `API/RESTLOGREL.tlpp`.
   - **Se a cópia antiga tiver algo mais novo que o Git**, levar para o clone, fazer commit e push **antes** de apagar qualquer coisa. Na dúvida, perguntar ao usuário.
4. Mover a pasta `Planilhas/` para dentro do clone; ela continua fora do Git. Se o `package-lock.json` for igual, também pode mover o `app/node_modules`. Senão, rodar `npm ci` em `app/`.
5. Apagar a cópia antiga, depois de olhar o que tem nela.
6. Gravar na memória do Claude da casa, que é separada da memória do trabalho:
   - a nova pasta;
   - a regra de pull, commit e push automáticos para este repositório.
7. Nesta seção, trocar "**migração pendente**" por "clone desde DD/MM/AAAA", e fazer commit e push.

## Fluxo da logística (contado pelo usuário em 15/11/2026)

1. O **PCP** decide quais pedidos saem no dia e manda a lista por e-mail para o faturamento e para a logística.
2. Um **analista** preenche a transportadora e a data de saída de cada pedido.
3. O **faturamento** emite a nota fiscal.
4. A **logística** abre o e-mail, imprime as notas fiscais e preenche a planilha ENVIOS 2026 (Google Sheets, 59 colunas, cerca de 19 envios por dia) pedido a pedido.

A tela substitui o passo 4: a data de saída (`C5_FECENT`) põe o pedido na aba Programação, o DANFE sai pelo botão do pedido e a logística lança só o transporte. A importação da ENVIOS 2026 o usuário vai fazer depois, pela própria tela.

**Documento explicativo** (para gestão e logística, imagens com dados fictícios): Claude Docs https://claude.ai/artifact/KdzWZkxgyB1P2AEbh2tXNz e PDF em `..\Comunicados\2026-11-logistica\Logistica - tela no Protheus.pdf`, gerado do `documento.html` da mesma pasta (padrão do comunicado RX Pedidos; Chrome headless, A4, escala 0,8).

**Comunicado de apresentação da tela** (19/11/2026, e-mail no padrão do RX Pedidos, prints com dados fictícios): `Comunicados/2026-11-apresentacao-logistica/` **no Git** (pedido do usuário: o comunicado fica no repositório com todos os elementos; a pasta antiga em `Documents\Videosoft\Comunicados\` foi movida para cá) (`email.html`, `email-gmail.html` com as imagens dentro, `email.txt`, PDF). Abre com o texto do usuário ("exterminar" a dependência de planilhas), explica SC5 + ZLC + ZLH, a planilha já no Protheus com Importação/Carga inicial no histórico, a tela aba por aba, a API para outras ferramentas (CRM dos vendedores) e o próximo passo: APIs das transportadoras (rastreio e cotação). Para refazer: `_gerador/` (API falsa `mock2.cjs`, roteiros `passos-prints.mjs` e `passos-entregue.mjs`, `gerar_log.py`) e o `README.md` da pasta. Depois da 1ª versão entrou o print do quadro "Entregas previstas para hoje" com o botão **Entregue** (`02b-entregas-hoje.png`), que o usuário notou que faltava. **A apresentação fica como foi enviada em 19/11** (não reescrever).

**Comunicado das atualizações** (25/11/2026, pedido do usuário: "um arquivo separado falando das atualizações, a apresentação eu enviei em 19/11" e "não deixe nada de fora"): `Comunicados/2026-11-atualizacoes-logistica/` (`email-gmail.html`, `email.html`, `email.txt`, PDF). Traz tudo o que entrou depois de 19/11 até a `2026-11-25b`, com prints novos (dados fictícios, API falsa `mock5.cjs`, roteiro `passos-25-11.mjs`, gerador `gerar_atualizacao.py`). A logística reversa ficou de fora, porque ainda não está na tela. Próxima atualização: um comunicado novo só com o que mudou depois deste.

## Job JAMEFENT: retirado (03/12/2026; voltou em 06/12 sem gravar a data, ver "Entregues na Jamef")

No mesmo dia foi feito um job (`JOB/JAMEFENT.prw`) que gravava a data de entrega dos envios da Jamef a partir do evento de entrega do rastreio. **O usuário pediu para retirar antes de compilar:** a logística prefere preencher a data manualmente, para ter mais controle. O fonte saiu do repositório (está no histórico do Git, commit `264b63c`). No lugar, a tela ganhou o botão **Rastrear na Jamef** (ver a seção abaixo).

## Botão "Rastrear na Jamef" na gaveta (03/12/2026, `2026-12-03d`)

Pedido do usuário: "colocar na tela do logrel o botão de rastreio igual está na LOGRASTRO".
- **API:** o GET `/logistica/pedidos` passou a trazer `jamef` (códigos da SA4 que são a Jamef, `TranspJamef()`) e `jamefAtivo` (`FindFunction("U_JAMEFRAS")`). A consulta usa a rota que já existia, `/logistica/rastreio/jamef`.
- **Tela:** na barra de NFs do topo da gaveta (`barraNotas(r)`), o botão fica ao lado do **Imprimir DANFE** de cada NF cuja transportadora é a Jamef. Para saber a transportadora da NF, `nfJamef()` olha o envio da NF (`r.envs`), depois o `transportadoraNf` (`F2_TRANSP`) e por último a do pedido. Assim, no envio parcial, só a NF que saiu pela Jamef tem o botão. Funciona também fora do Protheus, porque não usa o `jsToAdvpl`.
- **Janela** (`.modal.jamef`, por cima da gaveta; Esc fecha só a janela): resumo, CT-e, previsão, destinatário, comprovante (só http/https), eventos, aviso da Jamef e protocolo. Uma consulta por clique.
- **04/12/2026, pedido do usuário: cores do LOGRASTRO na janela** (só a tela; a API continua a `2026-12-03d`). A janela ficou no mesmo desenho do painel "Na transportadora · Jamef" do LOGRASTRO (commit `5397542` de lá):
  - **Resumo colorido pela situação** (`jm-status`, classe `jm-res ent|tra|atr`): **Entregue** em verde (hora do "ENTREGA REALIZADA"; no prazo ou N dias depois da previsão), **Em transporte** em laranja `#c2541f` (previsão e dias que faltam, último evento) e **Atrasado N dias** em vermelho. Atrasado = sem entrega e a previsão da Jamef já passou; sem previsão da Jamef, vale o prazo do envio da NF na tela (`env.et === 'env' && env.prazo === 'atrasado'`, calculado no `abrirJamef`).
  - Dados em grade (`jm-dados`): CT-e, previsão da Jamef, destinatário, comprovante e o tipo (só quando não é "Normal").
  - **Eventos do mais antigo para o mais novo** (antes era o contrário), bolinhas e linha na cor da situação; o último leva o selo "agora", "atrasado" ou "entregue"; sem entrega, o passo **Entrega** fica apagado no fim, com a previsão.
  - Textos legíveis: `STATUS_JM` (frases no lugar dos status da Jamef; o original fica no `title`), cidades em "Sao Jose dos Campos/SP" (`localJm`), datas "28/11/2026 às 08:00" (`quandoJm`).
  - **As funções `STATUS_JM`, `statusJm`, `localJm`, `isoJm`, `quandoJm` e o `jamefItem` são cópia do `rastreio.ts` do LOGRASTRO.** Mudou lá, mudar aqui (e vice-versa).
  - Testado com a API falsa (`mock5` + rota `/rastreio/jamef` com os cenários entregue, em transporte, atrasado e sem previsão) e Chrome headless: 25 verificações ok (cores, títulos, ordem, selos, passo Entrega, texto escapado, Esc fecha só a janela, celular sem rolagem lateral), sem erro de JavaScript. Pacotes regerados em 04/12. **Não testado no Protheus.**
- **Testado** com API falsa e Chrome headless: 17 verificações ok. Scripts no scratchpad, fora do Git.
- **Na mesma versão:** a rota `/rastreio` (LOGRASTRO) passou a trazer o `obsEntrega` (`C5_ZOBS`) na lista fechada do `PedidoRastreio`. Pedido do usuário: o comentário da logística aparece para quem rastreia. As outras observações continuam fora.

## Rotas
- `GET /api/v1/vs-financial-data/logistica/pedidos?de=AAAAMMDD&ate=AAAAMMDD` (padrão 365 dias, máximo 1100). A tela pede 01/01 do ano anterior até hoje.
- `PUT /api/v1/vs-financial-data/logistica/pedidos/:recno` (R_E_C_N_O_ da SC5). Só os campos enviados; responde o pedido no formato do GET, sempre (busca pelo número, sem filtro).
- `POST /api/v1/vs-financial-data/logistica/custos` (`2026-11-19a`): incluir/alterar/excluir uma cobrança da ZLC; responde o pedido como o GET (+ `itemCusto`, `avisoHistorico` se o histórico falhar). 409 `SEM_TABELA_CUSTOS` sem a ZLC.
- `GET /api/v1/vs-financial-data/logistica/historico?pedido=NNNNNN` (`2026-11-19a`): linhas da ZLH, mais novas primeiro.
- `POST /api/v1/vs-financial-data/logistica/pedidos/busca` `{"pedidos": [...]}` (até 500): pedidos pelo número, **sem filtro** de período, TES, tipo ou resíduo; responde `{versao, pedidos, naoEncontrados}`. A importação usa para os pedidos da planilha que não vieram no GET (lotes de 400). Criada em 13/11/2026 (`2026-11-13c`), depois que o usuário recebeu "Pedido fora da consulta" e pediu que a importação "aceite todos".
- `GET /api/v1/vs-financial-data/logistica/rastreio?q=<texto>` (`2026-12-02b`): rota da tela de **rastreamento** (consulta para outros usuários, menu `U_LOGRASTRO`), que é **outro repositório**: `itsRomuloGarcia/LOGRASTRO` (`C:\totvs\LOGRASTRO`). Acha por pedido, NF, CPF/CNPJ ou nome (CPF/CNPJ e nome só nos últimos 60 dias), monta pelo `ConsultaPedidos` e responde só os campos do rastreio (`PedidoRastreio`, lista fechada: sem custos, valores, reembolso, histórico, observações internas e telefone). Regras e decisões no CLAUDE.md do LOGRASTRO. **Ao mexer no `ConsultaPedidos`, lembrar que o rastreio usa o mesmo caminho.**
- `GET /api/v1/vs-financial-data/logistica/rastreio/jamef?pedido=&nf=&serie=` (`2026-12-03a`): eventos da **Jamef** para uma NF do pedido. Usada pelo botão da gaveta do LOGREL e pela linha do tempo automática do LOGRASTRO.
- `GET /api/v1/vs-financial-data/logistica/cotacao/pedido?pedido=` (`2026-12-03c`): dados do pedido para a aba **Cotação de frete** do LOGRASTRO (CEP de entrega, CPF/CNPJ, peso, volumes, valor dos itens sem resíduo e sem x923, tipo de frete). Desde `2026-12-04b` também `itens` (`{produto, descricao, quantidade}`, somados por produto, sem resíduo e sem x923), para a cotação calcular a carga pelo cadastro de embalagens.
- `POST /api/v1/vs-financial-data/logistica/cotacao/jamef` (`2026-12-03c`): cotação na **Jamef** (`U_JAMEFCOT`). A origem (CEP/CNPJ da SM0 e a filial da Jamef pelo `U_JAMEFFIL`) vem do servidor. Mostra valores, porque é a cotação. Um 4xx da Jamef volta como 422 com a mensagem dela.
  - A rota confere a NF no pedido (SD2) e se a transportadora da NF (`F2_TRANSP`) ou do pedido (`C5_TRANSP`) é a Jamef. Na SA4, a Jamef é reconhecida pela raiz do CNPJ `20147617` ou por "JAMEF" no nome.
  - Chama o `U_JAMEFRAS` do `JAMEFAPI.tlpp`. Esse fonte fica em `C:\totvs\API-JAMEF`, **fora deste repositório**, e tem regras e pendências próprias no CLAUDE.md de lá.
  - Responde sem `frete.valorFrete`.
  - A `/rastreio` ganhou `jamef` (códigos da SA4) e `jamefAtivo`.
  - Sem trava de acesso.
- **Previsão de entrega** (`2026-12-04a`, aba "Previsão de entrega" do **LOGRASTRO**; decisões e tela no CLAUDE.md de lá). Só prazo, **nenhum valor**. Sem trava de acesso.
  - `GET /logistica/previsao/cidades?uf=` (`PrevCidades`, `CidadesUf`): cidades da UF com cliente ou fornecedor (SA1 + SA2), com o CEP mais usado de cada uma (só CEP cuja UF pela faixa bate com a UF) e o total de cadastros.
  - `GET /logistica/previsao/destino?cep=` ou `?uf=&cidade=` (`PrevDestino`):
    - com o CEP: UF por `UfDoCep` (faixas dos Correios); cidade por `Cadastros` com o CEP exato (com e sem hífen), senão com o mesmo prefixo de 5 dígitos (`cidadeAproximada`), sempre da mesma UF. Sem UF = 404 `CEP_SEM_UF`;
    - com a cidade/UF: `NormCid` (maiúsculas, sem acento, só letras/dígitos/espaço) e o CEP mais usado de `CidadesUf`; sem cadastro = 404 `CIDADE_SEM_CADASTRO`;
    - `envios` (`EnviosUf`/`EnviosQry`, só se `C5_ZDTENV` e `C5_ZDTENTR` existem): SC5 com envio nos últimos `LG_PREV_DIAS` (730) e entrega ≥ envio (a **1ª tentativa**, `C5_ZDTENTR`, mesmo com reentrega), cidade/UF do cliente de entrega (SAE/SFE), mais os envios da ZLE (com `TemTab("ZLE")`), até `LG_PREV_MAX` (5000, `maisEnvios`). Cada envio: pedido, NF, envio, entrega, reentrega, transportadora (código e nome), cidade e `mesmaCidade`;
    - também `jamef` (`TranspJamef()`) e `jamefAtivo` (`FindFunction("U_JAMEFCOT")`).
  - `GET /logistica/previsao/jamef?cep=&data=AAAA-MM-DD` (`PrevJamef`): data hoje ou depois; origem da SM0 (`M0_CEPENT`, CNPJ) e filial por `U_JAMEFFIL`; **carga de referência** `LG_PREV_PESO` 10 kg, 1 volume, `LG_PREV_VALOR` 1000, `LG_PREV_M3` 0,05, `tipoTransporte` 1, devedor e remetente = a empresa. Responde só a previsão, a modalidade, a rota, a mensagem e o protocolo. 501 sem `U_JAMEFCOT`, 4xx da Jamef = 422 `JAMEF_RECUSOU`, 429 = 429, outro = 502. **Cada consulta cria uma cotação no sistema da Jamef.**
  - Toda consulta nova ao dicionário leva `LG_OWNER`.
  - **04/12/2026: compilada na homologação e testada pela API** (resultados no CLAUDE.md do LOGRASTRO): cidades em 1,2 s (SP), destino em até 1 s, histórico batendo com o GET da logística, prazo da Jamef em ~1 s, peso não muda o prazo (10 × 300 kg). **Achado: todo 4xx desta API chega como 500** (400, 404, 409, 422 de todas as rotas, antigas também), com a mensagem certa no `X-Erro` e o corpo trocado por `{"code":500,...}`. Causa (descoberta no MONITOR 0.3.3, 27/11): no REST TLPP do TOTVS Cloud, **`Break` sem objeto dentro do `Begin Sequence` não chega ao `Recover`**; a recusa tem de sair por `Exit` de um `Do While .T.` de uma volta e ser respondida depois do `End Sequence`. Até refazer as rotas nesse padrão, quem consome a API decide pelo texto do `X-Erro`, não pelo status.
- **Produtos e embalagens** (`2026-12-04b`, 04/12/2026). Pedido do usuário: cadastrar as dimensões dos produtos numa **tabela nova** (não SB1/SB5) para a cotação calcular a carga; quem cadastra, "a princípio somente a logística"; "alguns modelos saem com a base junto, não são todos" (vários volumes por produto); sem kits; começar pela cotação; usar o histórico dos pedidos para sugerir o peso. Sem trava de acesso.
  - Tabela **ZLV** (`U_LOGRELUPD`, opção Tabelas), uma linha por volume: `ZLV_FILIAL`, `ZLV_PRODUT` (tamanho do `B1_COD`), `ZLV_SEQ` (C 2), `ZLV_DESCRI` (C 40), `ZLV_ALTURA`/`ZLV_LARGUR`/`ZLV_COMPRI` (N 7,1, cm), `ZLV_PESO` (N 10,3, kg brutos do volume), `ZLV_UNIDAD` (N 5, unidades do produto por volume), `ZLV_ESPECI` (tamanho do `C5_ESPECI1`, mínimo 10) e o carimbo (`ZLV_CODUSR`, `ZLV_USUARI`, `ZLV_DTALT`, `ZLV_HRALT`). Índice 1 `ZLV_FILIAL+ZLV_PRODUT+ZLV_SEQ`.
  - **Conta da carga** (tela e LOGRASTRO, `cargaDe`): para `q` unidades, cada volume entra `ceil(q / unidades)` vezes; m³ = vezes × A × L × C / 1.000.000; peso = vezes × peso do volume. Totem com base = 2 volumes de 1 unidade; leitor que vai 4 por caixa = 1 volume de 4 unidades.
  - `GET /logistica/produtos?meses=` (1–36, padrão `LG_PROD_MESES` 12; `ProdLista`): produtos vendidos no período (`ProdVendidos`: SC6+SC5, sem x923, com pedidos, quantidade e última venda) mais os que só estão na ZLV; `volumes` da ZLV (`ProdVolumes`); `pesoBruto`/`pesoLiquido` da SB1; `historico` (`ProdHistorico`, últimos `LG_PROD_HIST` 24 meses): só pedidos com **um produto só** e `C5_PBRUTO > 0`, mediana por unidade de peso bruto, peso líquido e volumes, e a espécie mais usada. Também `temCadastro` (`TemTab("ZLV")`).
  - `POST /logistica/produtos` `{produto, volumes:[{descricao, altura, largura, comprimento, peso, unidades, especie}]}` (`ProdGrava`): troca todos os volumes do produto (apaga e grava de novo); `volumes: []` apaga a embalagem. Até `LG_PROD_VOLS` 9 volumes; medidas > 0 e ≤ 9999, peso > 0, unidades inteiras 1–9999. 409 `SEM_TABELA_PRODUTOS` sem a ZLV, 404 produto fora da SB1, 400 nos dados.
  - **04/12/2026: compilada na homologação (ZLV criada pelo usuário) e testada.**
    - GET em 0,4–0,6 s sozinho (727 produtos em 12 meses; a base da homologação só tem pedidos desde 31/10/2025, por isso 36 meses dá 730). Junto com o GET dos pedidos (4,3 s) chega a 4,5 s.
    - **Nenhum produto tem `B1_PESO`/`B1_PESBRU`** (todos 0): a sugestão útil é a do histórico (437 produtos). Muitos itens têm 1 kg por unidade no histórico (mini PCs, pinpads, fontes): a logística deve estar arredondando o `C5_PBRUTO`; o `C5_PESOL` vem igual ao bruto.
    - Os mais vendidos são itens `S...` (tipo OI) e terminais. Ver com a logística se quer esconder algum tipo da lista.
    - POST: 9 recusas, todas com o status certo (400/404); gravar 2 volumes, trocar por 1 e apagar no M060M057 funcionaram (decimais certos, carimbo do usuário); o produto ficou sem embalagem de novo.
    - Telas (cópia do `dist` com proxy só leitura para a homologação): aba Produtos e cotação do pedido 000009 sem erro de JS.
    - Ajuste depois do teste: a mensagem de medida fora da faixa agora cita "de 0,1 a 9999" (recompilar quando puder; não muda a versão).
  - As duas rotas novas usam o **padrão com `Exit`** (`Do While .T.` de uma volta, resposta de erro depois do `End Sequence`), então respondem **4xx de verdade**. As rotas antigas continuam devolvendo 500 com o `X-Erro`.
- **Sem trava de acesso na API** desde `2026-11-18a`. Pedido do usuário em 18/11/2026: "tire isso desse fonte VSACESSO ... as próximas APIs, não coloque, pergunte antes". Até a `2026-11-16a` as três rotas chamavam `U_VSAPIACE(.T., "U_LOGRELAPP")` (`MV_VSAPUSR` ou rotina no menu). **Não recolocar.** Em API nova, perguntar antes de pôr qualquer trava.

## Regras (decisões da 1ª versão, 13/11/2026 — a confirmar com o usuário)
- **Base** (API `2026-11-13b`): item da SC6 com `C6_BLQ <> 'R'` e
  - pedido **sem NF** em nenhum item (`NOT EXISTS` de `C6_NOTA` real): **todos**, de qualquer TES, `C5_TIPO` e emissão. Pedido do usuário em 13/11/2026: "Previstos tem que mostrar TODOS os pedidos não faturados da tela do pedido de vendas". Devolução/beneficiamento (D/B) pega nome, cidade e UF da SA2, e a tela mostra uma etiqueta com o tipo (`tipoNf`, `TIPO_NF`).
  - pedido **com NF**: emissão no período e (item com TES de saída que movimenta estoque (`F4_TIPO = 'S'` e `F4_ESTOQUE = 'S'`, SF4 com filial exata) em `C5_TIPO = 'N'`, **ou** pedido com `C5_ZDTENV` preenchido, de qualquer TES ou tipo (`2026-11-13c`), para que o importado apareça). O período da tela ("Emissão (pedidos com NF)") só vale para estes.
  - Antes (`2026-11-13a`): todos os pedidos passavam pelo filtro de TES, `C5_TIPO = 'N'` e período.
  - **Desde `2026-12-08a` é o contrário (ver 08/12/2026):** fora sempre é a **venda à ordem** (TES 523, `LG_TES_EXCLUI`), e a remessa por conta e ordem (TES 612, x923) aparece. Regra antiga, mantida como histórico: **Fora sempre** (`2026-11-13d`): item de remessa por conta e ordem, `SUBSTR(C6_CF,2,3) = '923'` (5923/6923). Segundo o usuário (13/11/2026), esse pedido é só fiscal e o transporte sai em outro pedido. Só no GET: a `/busca` da importação continua sem filtro, e o pedido gravado por ela não aparece na tela. Conferido em 13/11/2026 (`Planilhas/export.csv`, TES × CFOP dos pedidos de 2026): é a **TES 612** (`REMESSA MERCADORIA P/ CONTA E ORDEM TERC. VENDA ORDEM`), 6923 (14 pedidos) e 5923 (2). A venda à ordem correspondente é a TES 523 / 6118 (estoque N, 14 pedidos) e **não** foi excluída: perguntar ao usuário. Também entram nos Previstos, se estiverem sem NF: TES 550 (simples faturamento de venda futura, 5922/6922, estoque N, cerca de 308 pedidos/ano) e TES 560 (serviço ISSQN 5933/6933).
  - **Retornados** (`2026-11-13e`, pedido do usuário em 13/11/2026: "a mercadoria volta para a empresa e é enviada de novo em outra ocasião, com outro pedido"):
    - Campos novos e opcionais da SC5, que o usuário cria no SX3: `C5_ZDTRET` (data), `C5_ZMOTRET` (combo `1=Recusa;2=Endereco;3=Avaria;4=Outros`, também em `MOTRET_PADRAO`) e `C5_ZPEDREN` (pedido do reenvio, C 6). Escolhidos pelo usuário: sem CTE da devolução.
    - 5ª etapa `ret`, com prioridade sobre todas (data do retorno → Retornados, mesmo com entrega). A coluna ordena "aguardando reenvio primeiro" por padrão. Há o cartão de alerta "Aguardando reenvio", e a gaveta mostra "Reenvio do pedido X" no pedido novo.
    - Regras (tela e API): retorno exige envio e retorno ≥ envio; motivo e pedido só com a data (apagar a data limpa os dois); o pedido do reenvio existe na SC5 (`ExistePedido`, por SQL para não tirar a SC5 do registro), é outro pedido e o número é completado com zeros.
    - Retornado não entra no % no prazo (etapa ≠ entregue). Os indicadores não ganharam gráfico de retornos.
    - Os quadros passaram para 5 colunas (3 até 1500px, 2 até 1200px, 1 no celular). Não foi testado na tela.
  - Pedido sem NF mas com data de envio continua em Enviados (a etapa segue entregue > enviado > faturado > previsto).
- Cliente/loja/nome/grupo pelo `C5_CLIENTE/C5_LOJACLI`; grupo = `ACY_DESCRI` do `A1_GRPVEN` (só a descrição). Cidade/UF pelo cliente de **entrega** (`C5_CLIENT/C5_LOJAENT`).
- **Quadros** (calculados na tela, `montar()` do `painel.ts`):
  - Entregue = data de entrega final preenchida. Entrega final = `C5_ZNDENT` se `C5_ZREENTR` = Sim, senão `C5_ZDTENTR`. Reentrega sem a nova data fica em Enviados.
  - Enviado = `C5_ZDTENV` preenchida.
  - Faturado = algum item com NF real (`C6_NOTA` que não começa com X). NF de parte dos itens = marca "NF parcial".
  - Previsto = o resto.
- **Prazo** (sempre pela previsão da transportadora, `C5_ZDTPREV`): entregue com entrega final > previsão = atrasado; enviado com previsão < hoje = atrasado, até 2 dias = "vence"; sem previsão = fora do % no prazo.
- Frete cobrado = `C5_FRETE` + `C5_ZFRETE`; custo = `C5_ZVLRCTE` + `C5_ZVCTERE`. A comparação CTE × cobrado só usa pedidos com CTE lançado. Indicadores pela data de envio (exceto pontualidade, pelo mês da entrega).
- `C5_ZFRETE` é **caracter**: a API lê com `ValTxt` ("1.234,56", "1234.56", "R$ 150") e grava com ponto decimal ("1234.56"), que o `Val()` das outras APIs (RESTPEDIDOS) entende.
- **Gravação** direta na SC5 com `RecLock` (sem MATA410, sem gatilho/validação do SX3). Regras na API e na tela: envio ≥ emissão; entrega exige envio e ≥ envio; nova entrega ≥ envio; campos de reentrega só com Sim (marcar Não apaga os dados da reentrega); combos só com código do X3_CBOX; texto no tamanho do campo.
- Transportadora, volume, espécie, peso líquido e peso bruto **só editam antes da NF** (409 `PEDIDO_FATURADO`): depois da NF esses dados já saíram no documento. Frete destacado e não destacado são **só consulta** desde 15/11/2026 (ver abaixo).
- Opções de `C5_ZTPMAT`, `C5_ZINDICA`, `C5_ZREENTR` e `C5_ZTPPEDI` vêm do **X3_CBOX** (não fixas). C5_ZTPMAT: a lista informada tinha T duas vezes; o usuário corrigiu o SX3 em 13/11/2026 para `T=Terminal;P=Periferico;C=Catraca;D=Pedestal` (a lista reserva da tela, `TPMAT_PADRAO`, segue igual).
- Campos novos/opcionais da SC5 são conferidos no `ALL_TAB_COLUMNS` a cada GET: o que falta vira vazio, vai em `camposFaltando` e a tela desliga a edição (coluna inexistente derrubaria a thread do REST).

## Tela (`app/src/app/`)
- `painel.ts`: Quadros (4 colunas + cartões de alerta), Lista completa (um item por linha, ordenação, CSV), Indicadores, gaveta do pedido com o formulário. `graficos.ts` copiado do PCPREL sem mudança (paleta validada).
- `log.service.ts` (GET/PUT, mensagens de erro), `app.ts` (casca, Diagnóstico), `token.interceptor.ts` (renovação do token no REST, igual ao PCPREL), `erros.ts`.
- `styles.css`: o do PCPREL + bloco "Logistica (LOGREL)" no fim.
- `produtos.ts` (04/12/2026): aba **Produtos e embalagens** (última do menu). O `painel.ts` cria o módulo uma vez e só o religa ao conteúdo (`telaProdutos`), para a atualização automática dos pedidos não apagar o que está sendo digitado; os filtros do topo somem nessa aba; sair com embalagem não salva pede confirmação (`irPara`).
  - Números no topo: vendidos no período, com embalagem, sem embalagem (quantos dos 20 mais vendidos) e com sugestão do histórico. Busca, filtro (todos/sem/com), ordem (mais vendidos, última venda, código, descrição) e período (6/12/24/36 meses). 300 linhas e "Mostrar mais".
  - Clique na linha abre o editor embaixo: sugestões "Usar o histórico" (volumes por unidade ≥ 1,5 vira vários volumes com o peso dividido; < 0,75 vira um volume com várias unidades) e "Usar este peso" (`B1_PESBRU`), que preenchem peso, unidades e espécie e nunca as medidas; um quadro por volume, "+ Volume", prévia da carga para 1 e 10 unidades, Salvar (ou Enter), Cancelar e "Apagar a embalagem". No celular o editor fica preso à largura da tela (`position: sticky`).
  - Testada com API falsa em 04/12/2026 (31 conferências: filtros, sugestões, POST, apagar, confirmação ao sair, celular). **Não testada no Protheus.**
- Pacote: `powershell -ExecutionPolicy Bypass -File .\empacotar.ps1 -Ambiente homologacao|producao` (em `app/`). Local: `$env:LOGREL_REST` + `$env:LOGREL_AUTH` e `npm start`.
- **13/11/2026 (2ª), pedido do usuário** (tela já funcionando na homologação, com o VSACESSO compilado):
  - Cada quadro tem um seletor de ordem (`ORD_QUADRO`, lembrado no navegador): previstos por emissão (antigos/novos) ou previsão de saída; faturados por NF ou emissão; enviados por previsão de entrega ou envio; entregues por entrega.
  - **Importar planilha** (botão no topo, `importar.ts` + métodos `*Imp` do `painel.ts`): colar do Excel (tabulação) ou CSV (`;`/`,`, UTF-8 ou Windows-1252) → colunas reconhecidas pelo título (`autoMapa`, ajustáveis) → prévia por pedido (antes → depois, erros) → grava com o **mesmo PUT**, um pedido por vez, e mostra o resultado (baixável em CSV). Sem mudança na API.
  - Regras da importação: célula vazia não altera (opção para limpar); pedido sem zeros à esquerda é completado a 6; só pedidos da consulta carregada (fora do período = erro); pedido repetido = erro; datas dd/mm/aaaa, dd/mm/aa, aaaa-mm-dd ou número de série do Excel; combos pelo código ou pela descrição; transportadora pelo código ou nome único; CTE em notação científica = erro; dados de reentrega sem a coluna "Gerou reentrega" marcam Sim; mesmas regras da gaveta (`conferir`).
  - Regra nova na tela (gaveta e importação): reentrega só para pedido com data de envio. **Não está na API.**
- **13/11/2026 (3ª), pedido do usuário:** a importação só atualiza **Pedido, data de envio, previsão de entrega, data de entrega, tipo de material, CTE, valor do CTE, gerou reentrega, valor do CTE da reentrega e indicador de atraso** (`DA_PLANILHA` / `DESTINOS_IMP` no `importar.ts`). O resto (CTE e nova data da reentrega, transportadora, frete, volume, frete não destacado) só pela gaveta. As regras de título desses campos continuam no `REGRAS` para "segurar" a coluna: sem elas "CTE Reentrega" cairia em "Gerou reentrega" e "Nova Data Entrega" em "Data de entrega". O `DESTINOS` completo segue para os rótulos (`ROTULO`) da gaveta. `transpDe` removido (só a importação usava).
  - Consequência: pedido com reentrega = Sim só vira Entregue com a nova data (`C5_ZNDENT`), que agora só entra pela gaveta.
- **13/11/2026 (4ª), pedido do usuário depois de subir a 1ª carga:**
  - A importação mapeia também o **CTE da reentrega** (`cteReentrega` no `DA_PLANILHA`).
  - **Reentrega = Sim sem nova data** → nova data = data de entrega, e o pedido vai para Entregues. Fica no `montarPrevia`, com aviso na prévia. Para quem já subiu, basta reimportar a mesma planilha: só a nova data, o CTE da reentrega e o indicador mudam.
  - O combo (material/indicador) sem a opção vira **aviso**: o campo não muda e o resto da linha grava. Antes a linha inteira era recusada.
  - O `opcaoDe` agora reconhece pelas palavras (sem "de/do/da"). Com a lista reserva `INDICA_PADRAO`, 5 das 10 descrições da planilha casam: Atraso, Ausência, Divergência de endereço, Entrega agendada e Extravio (353 de 374 linhas). Material retido, Cliente trocou endereço, Loja em obra, Problema no CNPJ e Divergência de cubagem só casam se existirem no X3_CBOX real do `C5_ZINDICA` (não conferido daqui).
  - `Planilhas/LOGÍSTICA2.xlsx`: a aba "ENVIOS 2026" é igual à atualizada, mais a coluna "Indicador". Gerou `LOGISTICA2-importar.xlsx` (3.509 linhas, 11 colunas; simulação 3.509 ok, 90 com nova data = entrega, 331 indicadores ok com a lista reserva) e `LOGISTICA2-analise.xlsx` (as mesmas 150 linhas). A aba "Página56" é outro controle (QEPTA, NF, CFOP, OTIF…), com pedidos 30xxx–31xxx (= QEPTA). Ficou de fora: os 12 pedidos ≥ 30000 da planilha devem ser esse número, não o C5_NUM.
- **Planilha real** (`Planilhas/LOGISTICA.xlsx`, aba "ENVIOS 2026", 3.709 linhas, conferida em 13/11/2026): títulos `Pedido | Data de Envio | Prev. Entrega | Data de Entrega | Material | Depto. | CTE | Valor CTE | CTE Reentrega | Valor CTE Reentrega`. **Não tem** "Gerou reentrega" nem "Indicador de atraso" (reentrega = Sim sai do valor do CTE da reentrega). Pedido sem zeros (9 a 4.762; um 30961, provável erro de digitação).
  - Corrigido: "Prev. Entrega" caía em Data de entrega (regra `previs` → `prev`); `semValor()` lê "--", "-", "Não atende" como vazio, com aviso na prévia (antes, "--" ia para o CTE em ~250 pedidos); `numPedido` aceita "2604.".
  - Simulação (texto como o Excel copia + funções do `importar.ts`): 3.560 linhas ok e 149 com erro (94 pedidos repetidos, 41 materiais fora do combo, como Bobina, Insumos, Tubos, BALCÃO, CABINE e BASE CATRACA, 10 entregas antes do envio e 4 datas inválidas). Não confere emissão nem se o pedido está na consulta (precisa do Protheus).
  - Versão do usuário `Planilhas/LOGÍSTICA-atualizada.xlsx` (3.659 linhas, sem Depto., com "Gerou reentrega", materiais só T/P/C/D) separada em 13/11/2026: `LOGISTICA-importar.xlsx` (3.509 linhas, títulos do modelo, pedido e CTE como texto, "Não atende" → vazio; simulação 3.509 ok) e `LOGISTICA-analise.xlsx` (150 linhas / 85 pedidos, coluna Motivo: todas as linhas de pedido repetido, datas inválidas ou fora de 2025-2026, entrega ou previsão antes do envio, pedido ≥ 10000, CTE "G" e `6584120"`).
- Testado em 13/11/2026 só com API falsa (dados fictícios) e Chrome headless: quadros, gaveta, gravação (PUT só com campos alterados), regras, lista, indicadores, largura de celular, sem erro de JavaScript.

- **13/11/2026 (5ª), ajustes pedidos pelo usuário:**
  - **Gaveta:** salvar fecha a gaveta. O "Descartar" virou **Fechar** (pergunta se há alteração não salva).
  - **`C5_FECENT` editável** ("Data de saída (C5_FECENT)", chave `previsaoSaida`). Preencher a data copia o mesmo valor para a data de envio (`sincronizarSaida`, com um destaque rápido no campo). A API `2026-11-13f` faz o mesmo quando o corpo traz a data de saída sem `dataEnvio`.
  - **Indicadores:**
    - Motivos dos atrasos com % (`G.barras` ganhou `sub` e escala fixa opcional).
    - Card novo, **Comparação entre transportadoras** (`COMPARA`): % no prazo, atraso médio, tempo de entrega, custo médio do CTE (só pedidos com CTE), % reentrega e envios. A escolha fica no navegador (`compara`). O agregado `porTransp` serve o ranking e a comparação.
  - **Filtros:**
    - Transportadora, UF, tipo de material, tipo de pedido e situação viraram listas de caixas de marcar (`MULTI`, `desenharMulti`). Lista vazia = todos. A situação ganhou "Vencem em até 2 dias" separado de "No prazo".
    - **Filtrar por data:** emissão, data de entrega (final, com reentrega) ou previsão de entrega, de/até, sobre o que já foi consultado.
    - O período da consulta ao Protheus ficou numa linha própria ("Consultar no Protheus: emissão dos pedidos com NF"). Há o botão "Limpar filtros".
    - Marcar uma caixa não redesenha a lista (o foco do teclado não se perde; achado no teste).
  - **CSS:** a auditoria automática (botões com a cor padrão do navegador) deu zero no Edge. Ajustes: hover em `.btn`/`.btn.pri`/`.btn-txt`, "Hoje" com contorno, "Não/Sim" da reentrega sem o estilo de título, nome mais largo no gráfico de comparação. Se o usuário ainda vir botão sem cor, pedir qual: dentro do Protheus o navegador pode ser outro.
  - **Teste:** `npm start` + API falsa (dados fictícios) + Edge headless via puppeteer-core (scripts no scratchpad da sessão: `teste-tela/fake-api.js` e `teste.js`). Testados: filtros (2 transportadoras, situação, data, limpar), data de saída → envio, salvar fecha, Fechar, Retornados, comparação, celular (sem rolagem lateral). Nenhum erro de JavaScript.

- **15/11/2026, pedido do usuário** (API `2026-11-15a` + tela):
  - **Frete destacado (`C5_FRETE`) e não destacado (`C5_ZFRETE`) são só consulta** ("campo virtual para o usuário"). Saíram do `MapaCampos` (o PUT ignora essas chaves) e, na gaveta, viraram campos `readonly` sem `data-f` (classe `so-leitura`, borda tracejada). O GET continua mandando os dois, e os indicadores de frete cobrado não mudaram.
  - **Campos novos na SC5, editáveis só antes da NF** (grupo `COM`): `C5_ESPECI1` (espécie, `especie`, texto, a tela grava em maiúsculas, tamanho em `tamanhos`), `C5_PESOL` (`pesoLiquido`) e `C5_PBRUTO` (`pesoBruto`), numéricos, com até 4 casas na tela (`pesoTxt`). Lidos por `ColOpc` (campo inexistente vira vazio e vai em `camposFaltando`). Com API anterior a `2026-11-15a`, a tela desliga os três.
  - Têm que estar preenchidos **antes da emissão da NF-e**: a gaveta mostra o aviso "Antes da emissão da NF-e, preencha: …" (pedido sem NF) e "peso bruto menor que o líquido". São avisos, não bloqueiam salvar. Cartão novo nos Quadros: **Sem dados para a NF-e** (pedidos sem NF com espécie, peso líquido ou bruto vazio, `faltaNfe`). Decisão minha: o volume não entra nessa cobrança.
  - **Gaveta reorganizada:** Dados do pedido primeiro (transportadora, volume, espécie, pesos e os dois fretes só consulta), depois Envio e entrega, CTE, Reentrega e Retorno.
  - Lista completa ganhou as colunas Espécie, Peso líquido e Peso bruto. A importação por planilha não grava esses campos (só têm regra de título para "segurar" a coluna).
  - Testado com API falsa (dados fictícios) e Chrome headless (puppeteer-core): ordem dos grupos, fretes sem edição, PUT só com volume/espécie/pesos, pedido com NF com tudo desligado, celular sem rolagem lateral, sem erro de JavaScript. Pacotes de homologação e produção gerados em 15/11. **Não testado no Protheus.**

- **15/11/2026 (2ª), pedido do usuário** (API `2026-11-15b` + tela):
  - **Saída programada × envio separados** (escolha do usuário entre 3 opções): o `C5_FECENT` ("Saída programada") **não copia mais** para o `C5_ZDTENV`, nem na API (bloco do `04-regras` removido) nem na tela (`sincronizarSaida` removido). O envio só é gravado quando o pedido sai. Na gaveta, aviso "a saída programada passou e o pedido não saiu". Pedidos gravados entre a `13f` e a `15a` continuam com envio = saída (aparecem como "saiu").
  - **Aba Programação** (`telaProgramacao`, `cartaoKb`), entre Quadros e Lista: kanban de saídas sobre os filtros do topo.
    - Colunas: **Não saíram** (saída programada < hoje e sem envio, com "há N d") → **Hoje** (programados para hoje + os que saíram hoje programados para outro dia) e os próximos dias úteis até 5 colunas (fim de semana só aparece se tiver pedido) → **Depois** → **Sem programação** (sem saída e sem envio, quadro previsto/faturado; com NF primeiro; 60 por vez).
    - **Arrastar** o cartão para um dia grava `previsaoSaida` (mesmo PUT, `gravarRapido`); para "Sem programação" limpa a data. "Não saíram" e "Depois" não recebem. Cartão que já saiu não arrasta.
    - Botão **Saiu** (cartões de hoje, de dias passados e de "Não saíram") grava `dataEnvio` = hoje e mantém a data programada (mostra "programado X, saiu atrasado"). **Desfazer** só no mesmo dia e sem entrega/retorno.
    - Cartão mostra NF ou "Sem NF", "Falta dado da NF-e" (`faltaNfe`), volume, peso bruto e a observação da entrega. Clique abre a gaveta.
    - Card separado **Entregas previstas para hoje** (pedido do usuário): enviados/entregues com `C5_ZDTPREV` = hoje. Botão **Entregue** grava a data de entrega de hoje (`dataNovaEntrega` quando reentrega = Sim).
    - Resumo: saem hoje (saíram / falta sair), não saíram, entregas previstas hoje, com NF sem programação.
    - Com API anterior à `15b` a aba fica só para consulta, com aviso, para não gravar envio sem querer pela cópia antiga.
    - No toque (celular) o arrastar do HTML5 não funciona: reprogramar pela gaveta.
  - **`C5_ZOBS` = observações da entrega** (texto livre, `obsEntrega`): textarea no fim de "Envio e entrega", na busca, na Lista e no cartão da programação. Opcional (`ObsSql`): o tipo da coluna sai do `ALL_TAB_COLUMNS`; BLOB/CLOB (memo real) é lido com `DBMS_LOB.SUBSTR` (até 2000 bytes), senão direto. Memo não tem limite de tamanho no PUT nem `maxlength` na tela e grava quebra de linha como CRLF; campo caracter vira uma linha (quebra = espaço). **Não conferido** se o C5_ZOBS é caracter ou memo no ambiente.
  - Testado com API falsa e Chrome headless: colunas, arrastar para um dia e de volta, Saiu, Entregue, Desfazer, a saída na gaveta sem mexer no envio, observação com 2 linhas, celular sem rolagem lateral da página, sem erro de JavaScript. Pacotes regerados em 15/11. **Não testado no Protheus.**

- **15/11/2026 (3ª), pedido do usuário: DANFE e carta de correção pela tela** (só `LOGRELAPP.PRW` + tela; a API não muda):
  - Caminho: a tela chama `ProJsToAdvplService.jsToAdvpl("danfe"|"cce", '{"nota","serie","pedido"}')` (`Api.nota` no `app.ts`, só dentro do Protheus) e a `Static Function JsToAdvpl` do `LOGRELAPP.PRW` posiciona a SF2 (índice 1, nota+série) e chama a rotina **padrão** da SPEDNFE na thread do SmartClient: as telas padrão abrem por cima do app. O usuário acredita que o DANFE é o padrão do Protheus.
  - DANFE: `SpedDanfe()`, com as perguntas `NFSIGW` preenchidas antes (`SetMVValue`, achando da/até nota, série e tipo de operação = 2 pelo texto do `X1_PERGUNT`). Se o preenchimento falhar, a pergunta abre com os últimos valores.
  - Carta de correção: a primeira que existir de `SPEDCCE`, `SPEDNFECCE`, `SPEDCCEREMESSA`, `SPEDCCEREM`, `SPEDNFECARTA`, chamada por macro com `("SF2", recno, 4)`. **Nome não confirmado:** se nenhuma existir, a mensagem lista as funções `*CCE*` do RPO (`GetFuncArray`) para acertar o nome.
  - Antes, se `F2_CHVNFE` está vazia, pergunta se quer seguir (nota provavelmente não transmitida). Erro na rotina padrão vira `MsgStop` com a descrição e o começo da pilha (sem console no TOTVS Cloud). `Private` `cCadastro`, `aRotina`, `bFiltraBrw` e `aFilBrw` declarados porque rotinas de browse costumam esperar.
  - Tela: barra no topo da gaveta com cada NF do pedido (número, série, data) e os botões **Imprimir DANFE** e **Carta de correção**, com aviso quando passou de 30 dias do faturamento. Botão **DANFE** no cartão da Programação. Fora do Protheus (npm start), botões desligados ou com aviso.
  - Testado só fora do Protheus (botões, aviso, sem erro de JavaScript). **A testar pelo usuário no Protheus**: compilar `LOGRELAPP.PRW` e `logrel.app`.

- **16/11/2026, retorno do teste no Protheus + pedido do usuário** (API `2026-11-16a`, `LOGRELAPP.PRW` e tela):
  - Teste do usuário: **DANFE OK**; a carta de correção **abre e grava**, mas para imprimir era preciso entrar na SPEDNFE.
  - **Impressão da CC-e:** ao fechar a tela da carta de correção, `MsgYesNo` pergunta se quer imprimir (avisa que a CC-e precisa estar vinculada na SEFAZ para sair com protocolo). Botão novo **Imprimir CC-e** na barra da NF (`jsToAdvpl("cceimp")`) para imprimir depois, sem abrir a digitação. `ImprCCe` acha a rotina no **menu da SPEDNFE** (`FWLoadMenuDef("SPEDNFE")`, `AcaoMenu` recursivo: título + pai com CC-e/carta/correção **e** imprimir) e chama como o browse (`("SF2", recno, opção)`, ou a ação como está se já tiver parênteses). Sem menu: tenta `SPEDCCEIMP`, `SPEDIMPCCE`, `SPEDCCEPRT`, `SPEDPRTCCE`, `SPEDCCEPRINT`, `SPEDNFECCEIMP`, `IMPCCE`, `PRTCCE`. Sem nada: `MsgStop` com os títulos do menu e as funções `*CCE*` do RPO. **Nome da rotina de impressão não confirmado.**
  - **Números de série** (igual ao RX Pedidos): cada item ganha `numerosSerie` = `[[serie, nf], ...]` da **Z01** (`Z01_PEDIDO`, `Z01_ITEM`, `Z01_SERIE`, `Z01_NFEDO`), com e sem NF, `(Z01_FILIAL = ' ' OR = xFilial SC6)`, `Z01_SERIE <> ' '`, lotes de 900 pedidos (`NumerosSerie`/`SerieLote`, etapa `02c-series`, vale para GET, PUT e `/busca`). `TemZ01` confere tabela e colunas no `ALL_TAB_COLUMNS` antes; sem elas, itens sem séries e `Z01` em `camposFaltando`. O `serie` do item continua sendo a **série da NF**.
  - Tela: as séries ficam **na linha do produto**, na tabela Itens da gaveta (`seriesItem`, pedido do usuário no mesmo dia): "Nº de série · N de Q un" e uma etiqueta por série; a NF da série só aparece quando difere da NF do item ("sem NF" quando o item tem NF e a série não). Sem série, nada. A busca do topo acha pela série. (A 1ª versão, um bloco no topo da gaveta, `seriesHtml`, foi trocada.)
  - Testado com API falsa (dados fictícios) e Chrome headless: séries na linha do produto (1 série, sem série, 14 séries), busca pela série, celular sem rolagem lateral, sem erro de JavaScript. Pacotes regerados em 16/11 09:50. **Não testado no Protheus.**
  - **2º teste:** a impressão da CC-e **não foi achada**: o `FWLoadMenuDef("SPEDNFE")` não tem nenhuma opção de CC-e (Pesquisar, Wiz.Config., Parâmetros, Status Sefaz, Transmissão, Contribuinte, Danfe > Imp. Padrão/Imp. Etiqueta, Monitor, Visualiza Doc., Filtro, Exportar, Legenda, Inutilização) e o `*CCE*` pegava ACCESS. Diagnóstico refeito (`FuncoesCce`: SPED* de evento/impressão, CCE sem ACCESS, CARTA, CORREC; e `RotinaCce`, a rotina que abre a CC-e). Perguntado ao usuário o caminho que ele usa na SPEDNFE para imprimir a CC-e. Avisos W0003 (`oErr` sem uso) removidos. **3º teste:** com esse diagnóstico, o botão deixou a tela do Protheus **azul por 5 minutos** sem abrir nada. Causas prováveis: `GetFuncArray("SPED*")` varrendo o RPO inteiro, ou um nome adivinhado novo (`SPEDCCEIMPR`, `IMPRCCE`, `CCEIMP`) que existia e foi chamado às cegas. Corrigido: só máscaras `*CCE*` e `*CARTA*`, e nome fora do menu só é chamado com `MsgYesNo` mostrando o nome. **Não chamar rotina por nome adivinhado sem confirmação.**
  - **Final: carta de correção RETIRADA da tela** (pedido do usuário depois da tela azul): a tela e o `LOGRELAPP.PRW` ficaram **só com o DANFE** (`AcaoNf = 'danfe'`; `JsToAdvpl` só trata "danfe"; `CartaCorrecao`, `ImprCCe`, `AcaoMenu`, `RotinaCce`, `FuncoesCce` e `ArrToTxt` apagados). A CC-e continua sendo feita e impressa pela SPEDNFE. A digitação abria por um dos nomes `SPEDCCE`…, mas a impressão não está no `MenuDef` da SPEDNFE deste ambiente: não voltar a isso sem o caminho exato que o usuário usa.

- **18/11/2026, erro 500 na produção** (API `2026-11-18a`, só o `RESTLOGREL.tlpp`):
  - Diagnóstico do usuário: GET `/logistica/pedidos` com "Erro 500 Internal Server Error", sem mensagem, e a versão da API "ainda não carregou".
  - Causa provável: homologação e produção estão no **mesmo Oracle**. As 3 consultas ao `ALL_TAB_COLUMNS` (`ColunasExistentes`, `ObsSql`, `TemZ01`) não filtravam o `OWNER`. Na produção, as colunas `C5_Z*` (e a `Z01`) da homologação pareciam existir, a query usava coluna inexistente e a thread caía sem passar pelo Recover (500 sem `X-Erro`). Corrigido com `OWNER = SYS_CONTEXT('USERENV','CURRENT_SCHEMA')` (`LG_OWNER`), o mesmo filtro do `RESTPANORAMAESTOQUE`. **Toda consulta nova ao dicionário do Oracle leva esse filtro.**
  - O `BuildErro` passou a mandar `Access-Control-Expose-Headers: X-Erro, X-Erro-Etapa`. A tela roda na porta do app e o REST em outra (CORS), então antes o navegador escondia o `X-Erro` e a tela só mostrava "Erro 500".
  - Se os campos ainda não foram criados na produção (`U_LOGRELUPD`), a tela abre com eles em "Campos que faltam na SC5" e sem edição.
  - Na mesma versão saiu o `U_VSAPIACE` das três rotas, a pedido do usuário (ver Rotas). A API não depende mais do `VSACESSO.tlpp`.
  - **Não testado no Protheus.**

- **18/11/2026, planilha `Planilhas/LOGÍSTICA181126.xlsx`** (aba "Página57", 3.732 linhas, as 11 colunas do modelo de importação; fora do Git):
  - Separada com as regras do `importar.ts`/`montarPrevia`/`conferir` (sem a emissão, que precisa do Protheus):
    - `LOGISTICA181126-importar.xlsx`: 3.547 linhas, com pedido e CTE como texto e datas dd/mm/aaaa. Em relação à `LOGISTICA2-importar.xlsx` de 13/11: 66 pedidos novos, 242 com mudança e 3.239 iguais (a tela pula os iguais).
    - `LOGISTICA181126-analise.xlsx`: 182 linhas (168 de pedidos repetidos com dados diferentes, 9 entregas antes do envio, 1 data "17/04/26/26", 1 previsão antes do envio e os CTEs "G", `6584120"` e "OY794027905BR"). Uma segunda aba traz os avisos das linhas que vão na importação.
  - Os **repetidos (78 pedidos)** são entregas parciais: o mesmo pedido sai em 2 ou 3 envios, com material, CTE e datas diferentes. A SC5 só guarda um envio e um CTE por pedido. **Regra a decidir com o usuário.** Outros 3 pedidos repetidos tinham linhas idênticas e vão uma vez só.
  - **Importação na produção (18/11):** a tela deu "Pedido não encontrado no Protheus" para 163 pedidos. A `/busca` chamada direto com Basic Auth (usuário de API do `C:\totvs\credenciais.txt`) achou 161, em 2 s para 400 pedidos. Só 001185 e 003265 não existem para a API. São pedidos com NF, cuja TES não movimenta estoque e que ainda não tinham envio, por isso fora do GET. A busca da tela falhou na hora, e a causa não foi apurada: se voltar, pedir o aviso do topo da importação.
  - **Os 161 foram gravados pela API**, com o mesmo PUT e as regras do `montarPrevia`/`alteracoes`/`conferir` (célula vazia não altera; 6 com reentrega, nova data = data de entrega), a pedido do usuário. Depois a simulação de novo deu os 161 iguais. O relatório está em `Planilhas/LOGISTICA181126-gravados-api.xlsx`. Na produção, os combos vêm do SX3 sem acento (`Periferico`, `Divergencia endereco`…).
  - A importação da tela recusou 000034 (envio 26/01 < emissão 27/01) e 002129 (envio 18/05 < emissão 22/05): é erro na planilha.
  - 22 linhas trazem indicador sem par na lista reserva da tela: Material retido (13), Cliente trocou endereço (3), Loja em obra (3), Divergência de cubagem (1), Problema no CNPJ do cliente (1) e Recusa (1). Esses só gravam se existirem no X3_CBOX do `C5_ZINDICA`; senão, a prévia avisa e o resto da linha grava.

- **19/11/2026, pedido do usuário: custos de frete (ZLC) e histórico (ZLH)** (API `2026-11-19a`, `LOGRELUPD.prw` com a opção Tabelas, tela).
  - **Por quê:** a transportadora às vezes manda o CTE com valor diferente do combinado e o usuário precisa registrar o contato até o ajuste. O pedido pode ter mais de uma reentrega e outras taxas (armazenagem). O usuário escolheu **tabela própria** em vez de campos novos na SC5 ("a quantidade de campos na aba expedição pode confundir") e quis o histórico completo na **mesma API** (sem API nova). Não existe cotação com o valor real: só `C5_FRETE`/`C5_ZFRETE` (cobrado do cliente), então a divergência é marcada à mão.
  - **Decisões do usuário:** tipos E/R/A/D/O e situações D/C/A/I como propostos ("se faltar algo depois, eu ajusto"); exclusão por qualquer usuário porque fica no histórico; importação continua (pode precisar na homologação); a planilha não será mais importada na produção.
  - **ZLC** (custos): `ZLC_FILIAL+ZLC_PEDIDO+ZLC_ITEM` (índice 1) e `+ZLC_SITUA` (índice 2). `ZLC_ITEM` = `MAX` + 1 contando os excluídos (`ProxItem`). `ZLC_OBS` é **C 250** (não memo, para não depender de memo real no TOTVS Cloud). `ZLC_CTE` = tamanho do `C5_ZCTE` com mínimo 20. Exclusão lógica com carimbo de quem excluiu.
  - **ZLH** (histórico): uma linha por campo alterado (`HistTxt` em texto; combo vira "D - Divergente", data dd/mm/aaaa, valor 1.234,56). Ação I/A/E; origem 1 tela, 2 importação (`"origem":"importacao"` no PUT, a tela manda na importação), 3 carga inicial. Grava a SC5 do PUT e a ZLC do POST de custos. Erro no histórico não desfaz a gravação: vai em `avisoHistorico` e a tela mostra.
  - **API:** `TemTab` confere SX2 + colunas no `ALL_TAB_COLUMNS` com `LG_OWNER`. GET manda `custos` por pedido (lotes de 900), `temCustos`, `temHistorico`, `opcoes.tipoCusto`/`situacaoCusto` (X3_CBOX). Com a ZLC, as chaves `cte`/`valorCte`/`cteReentrega`/`valorCteReentrega` do PUT (importação) gravam na 1ª cobrança E/R da ZLC (`CustoDoPedido`), não na SC5. Rotas só nos formatos que já funcionam no TOTVS Cloud (GET com query, POST simples, sem DELETE nem dois parâmetros de caminho). Usuário por `RetCodUsr()`/`UsrRetName()`, como o RESTPCPREL.
  - **Compatibilizador:** `U_LOGRELUPD` → **Tabelas** (`CriaTab`, mesmo caminho do `VSHISTUPD` do RX Pedidos, que já rodou na homologação: SX2/SIX copiados da SC2, campos copiados de C2_FILIAL/C2_OBS/C6_QTDLIB/C2_DATRF). Tabela nova pede sair e entrar e rodar de novo; aí oferece a **carga inicial** (`Carga`/`GravaCarga`): CTE e CTE da reentrega da SC5 → cobranças E e R, com linha de histórico origem 3, pulando pedido que já tem ZLC (mesmo excluída); no fim a **conferência** soma SC5 × ZLC.
  - **Tela:** a gaveta perdeu o grupo "CTE da transportadora" e os campos de CTE da reentrega; ganhou os blocos **Custos de frete** (lista, total, formulário que grava sem fechar a gaveta, sugere Envio → Reentrega → Outra taxa) e **Histórico de alterações** (lido ao abrir). Quadros: KPI e marca no cartão "custo em divergência" e opção no filtro Situação. Lista: CTEs, Custo de frete, Cobranças, Custo em divergência. Indicadores: custo = todas as cobranças, KPI de divergência, comparação "% custo em divergência". Aviso "Falta lançar o CTE do envio em Custos de frete". Sem a ZLC (`temCustos` falso), tudo como antes.
  - Testado com API falsa (dados fictícios) e Chrome headless: incluir, editar, editar sem mudança, validação, excluir, histórico (pedido, cobranças, carga inicial), PUT do pedido no histórico, aviso de CTE, filtro, Lista, Indicadores, celular sem rolagem lateral, sem erro de JavaScript. Pacotes de homologação e produção gerados em 19/11. **Não testado no Protheus; fontes não compilados.**

- **19/11/2026 (2ª), depois de compilar e criar as tabelas na homologação (pedido do usuário):**
  - **Custos visíveis:** "no detalhamento do pedido, as informações de CTE ficam escondidas". O bloco **Custos de frete** virou um grupo do formulário (`fieldset.grupo-custos`), sempre aberto, **logo abaixo de "Envio e entrega"** (antes era um `<details>` fechado depois do formulário). Os campos da cobrança não têm `data-f` e os botões são `type="button"`: não entram no PUT do pedido. O formulário da cobrança virou `div.cform` com `cform-grade` (não é mais fieldset dentro de fieldset). O Histórico continua no fim, fechado.
  - **Exportar XLSX** (botão no topo, `abrirXlsx`/`desenharXlsx`/`gerarXlsxArquivo`): janela com o recorte (todos, previstos, faturados, enviados, entregues, atrasados = `prazo === 'atrasado'` em trânsito ou entregue, retornados, custo em divergência), cada um com a contagem; "Aplicar os filtros da tela" (padrão ligado); abas Pedidos (45 colunas, com custos ou CTE da SC5 conforme `temCustos`), Itens e Custos de frete. A escolha fica no navegador (`logrel-xlsx`). Arquivo `logistica-<recorte>-<AAAA-MM-DD>.xlsx`. `xlsx.ts` copiado do `RX-Pedidos/TELA-RX` (tabela do Excel, Tahoma 10, zip sem compressão; confirmado no Protheus em 17/11 no RX). O CSV da Lista continua.
  - Testado com API falsa e Chrome headless (28 verificações: custos logo abaixo de Envio e entrega e visíveis sem clique, recortes com contagem, download real do .xlsx com 3 abas conferido pelo zip, celular sem rolagem lateral, sem erro de JavaScript). Pacotes regerados em 19/11. Só a tela mudou (API e LOGRELUPD iguais à 1ª de 19/11).

- **19/11/2026 (3ª): planilha `Planilhas/LOGÍSTICA.xlsx` de 19/11 x homologação** (só leitura, relatório `Planilhas/LOGISTICA-conferencia-homologacao-2026-11-19.xlsx`, fora do Git):
  - 3.732 linhas, 3.639 pedidos, 81 repetidos. Nos dois: 2.672 (2.545 iguais, 59 repetidos, 26 com valor diferente, 42 com envio só na planilha: 30 com "envio antes da emissão", quase todos 003406–003445, que na homologação são **outros pedidos** criados lá depois da cópia; 6 entrega antes do envio; 1 previsão antes do envio; 5 sem regra que barrasse: 000703, 001050, 001593, 002122, 002159).
  - **A homologação é uma cópia antiga:** 948 pedidos da planilha (de ~003271 em diante, agosto a novembro) não existem lá. A comparação com a **produção** (só leitura) foi bloqueada pela permissão automática do Claude Code: falta rodar.
  - 19 existem e não aparecem: 13 remessa por conta e ordem (TES 612, fora por regra), 2 TES 610 sem envio (000039, 000432), 1 TES 611 e 1 TES 502 sem envio, 2 sem NF.
  - 93 no Protheus com NF e fora da planilha (até agosto): 89 faturados sem envio (TES 502: 31, 694: 22, 611: 15, 607: 8, 531: 5…), 2 enviados (000287, 003431), 2 entregues (000017, 000144).
  - **Pedido do usuário:** "a TES 610 foi utilizada no início da operação… considere ela" → API `2026-11-19b`: `LG_TES_INCLUI` (`'610'`) entra no filtro dos pedidos com NF como se movimentasse estoque (`OR SC6.C6_TES IN (...)`, sem exigir `C5_TIPO = 'N'`).

- **19/11/2026 (4ª), pedido do usuário: telefone do cliente** (API `2026-11-19c` + tela): `telefone` (cliente de **entrega**, `C5_CLIENT/C5_LOJAENT`) e `telefoneCliente` (cliente do pedido), `A1_DDD` + `A1_TEL` (`A2_*` na devolução/beneficiamento), montados por `Fone` como "(DDD) número". Tela: só em **Cliente e pedido** da gaveta (o usuário pediu para **não** pôr no topo), com link `tel:`; os dois quando são cadastros diferentes; "não cadastrado" sem telefone. Também na busca, na coluna "Telefone (entrega)" da Lista e no XLSX (aba Pedidos, os dois). Testado com API falsa e Chrome headless.

- **19/11/2026 (5ª), produção validada pela API (só leitura, a pedido do usuário):** `2026-11-19c`, `temCustos`/`temHistorico` verdadeiros, GET em 6 s com 4.076 pedidos. Carga inicial às 10:27 (3.344 pedidos com CTE na SC5, nenhuma diferença SC5 × ZLC) e importação da planilha pela tela às 10:36 (75 pedidos sem CTE na SC5 ganharam a cobrança direto na ZLC, origem 2). ZLC: 3.509 cobranças (3.419 Envio + 90 Reentrega), R$ 1.487.237,23. 1 cobrança sem data (001426, reentrega sem nova data). Histórico com o usuário certo (`romulo.garcia`) também nas linhas gravadas pela API. Detalhe cosmético: a cobrança criada pelo PUT tem o resumo "E - Envio - CTE…" (`ResumoCusto` usa o código do combo) e a da carga, "Envio - CTE…".
  - **Planilha de 19/11 × produção** (`Planilhas/LOGISTICA-conferencia-producao-2026-11-19.xlsx`): 3.621 dos 3.639 pedidos na tela, 3.533 iguais; 77 repetidos (entregas parciais, um envio só no pedido); 10 não importados por erro na planilha (000034 e 002129 envio antes da emissão; 001050 data "17/04/26/26"; 000230, 000569, 000681, 002128, 002812, 003568, 003569 entrega antes do envio); 1 diferente (000019). Fora da tela: 13 remessa por conta e ordem (TES 612, por regra), 2 inexistentes (001185, 003265) e 3 com envio que não entram (000710 TES 611, 001064 TES 502, 003973 TES 693: provável resíduo, não conferido). No Protheus com NF e fora da planilha: 206 faturados sem envio (63 de novembro).

- **22/11/2026, pedido do usuário: planilha Google igual à do RX Pedidos**, conectada ao Protheus e atualizada a cada 15 min. Arquivo `planilha/Codigo.gs`.
  - **Mesmo molde do `RX-Pedidos/PCPREL/planilha/Codigo.gs`:**
    - propriedades `PROTHEUS_URL`/`PROTHEUS_USUARIO`/`PROTHEUS_SENHA`/`DIAS`;
    - gatilho de 15 min;
    - `LockService`;
    - aba Atualizacao com 200 execuções;
    - erro pelo `X-Erro`/`X-Erro-Etapa`.
  - **Usa o `GET /logistica/pedidos` sem mudança de API** (acesso só por Basic Auth desde a `2026-11-18a`). `de` = hoje − `DIAS` (padrão 365, igual à tela).
  - **Regras copiadas da tela:** `montar_` = `montar()` do `painel.ts`, com retorno antes de tudo, entrega final, prazo pela previsão, "vence" ≤ 2 dias, cobrado = `C5_FRETE` + `C5_ZFRETE` e custo pela ZLC ou CTE da SC5.
  - **Abas:** Pedidos, Itens e Custos de frete têm as mesmas colunas do Exportar XLSX. Resumo traz pontos de atenção, quadros, transportadoras e entregues por mês. Cor só nas células Quadro e Situação da entrega, como no RX.
  - **Testado** no Node com uma imitação do Apps Script e a API falsa do comunicado (`Comunicados/.../_gerador/mock2.cjs`, 97 pedidos fictícios), com e sem ZLC: sem erro, abas e cores conferidas. **Não testado no Google**; a planilha ainda não foi criada.

- **23/11/2026, pedido do usuário: melhorias na tela** (API `2026-11-23a` + `logrel.app` + `LOGRELUPD` + planilha).
  - **Informação faltando nos Quadros:** o usuário escolheu, entre 2 opções, o **filtro em cada quadro**, em vez de uma coluna separada.
    - `pendencias()` em `painel.ts` calcula as pendências por etapa e as guarda em `Reg.pend`. `PEND_TXT` tem os textos do filtro e do selo.
    - Cada coluna tem o select `data-filtro-quadro` (`e.fQuadro`, não guardado no navegador). O cartão ganha o selo `.pill.falta`, e o "aguardando reenvio" fica com o selo próprio.
    - Com filtro ligado, os Entregues antigos aparecem.
    - Na Lista, no XLSX e na planilha Google: coluna "Informação faltando".
  - **Cards que filtram (`button.kpi`, `e.fGlobal`):** "Com informação faltando" e **"Saíram hoje"** (`dataEnvio` = hoje, pedido do usuário). Clicar liga; clicar de novo, ou na faixa `.filtro-ativo`, desliga.
  - **Observação do retorno, na ZLH e não na SC5** (API `2026-11-23b`). A 1ª versão (`2026-11-23a`, commit `996348d`) usava um campo novo `C5_ZOBSRET`. O usuário não quis "poluir" a SC5, e ninguém tinha criado esse campo. Ele então criou o **`ZLH_OBS`** na ZLH pelo Configurador, sem compatibilizador; tipo e tamanho não foram conferidos daqui. O `LOGRELUPD` voltou a ter 17 campos.
    - **Gravação:** a chave `obsRetorno` do PUT fica fora do `MapaCampos`. Se for diferente da atual (`ObsRetAtual`), `GravaObsRet` grava uma linha `ZLH_CAMPO = OBSRET` com:
      - ação I/A/E (E = texto vazio);
      - texto inteiro no `ZLH_OBS`;
      - `UmaLinha` em VALANT/VALNOV, para o Histórico mostrar.
    - Só com data do retorno (`lRetCampos`, mensagem `SEM_RETORNO`). Sem ZLH/`ZLH_OBS` (`TemObsRet` = `TemTab("ZLH")` + `ColunasDe("ZLH")`), a gravação devolve `CAMPO_INEXISTENTE` com "ZLH_OBS". Um erro na linha vira `avisoHistorico`.
    - **Leitura:** `ObsRetornos`, no fim do `ConsultaPedidos`, lê todas as linhas OBSRET da filial (são poucas) e fica com a última de cada pedido. Memo real é lido por BLOB/CLOB (`ObsZlhSql`). `tamanhos.ZLH_OBS` só vai se o campo for caracter.
    - **Tela:** `CAMPO.obsRetorno = 'ZLH_OBS'` (chave de `faltando`), textarea no bloco Retorno, `RETORNO`/`OBS`, limpa junto com a data do retorno. Com API anterior a `2026-11-23b`, o campo fica desligado.
  - **Endereço e C5_MENNOTA na gaveta:** C5_MENNOTA só para leitura (escolha do usuário).
    - O endereço vem do mesmo cadastro da cidade/UF: `EndCol` usa SAE/SFE, com `A1_END`/`A1_COMPLEM`/`A1_BAIRRO`/`A1_CEP` ou os `A2_*`.
    - Coluna inexistente vira `' '`, conferida em `ColunasDe("SA1"/"SA2")`.
    - `A1_ENDENT` (endereço de entrega do cadastro) não é usado.
    - `ObsSql` ficou genérico (C5_ZOBS e C5_MENNOTA), lendo memo real por BLOB/CLOB.
  - **Período saiu do topo:** `consultar()` usa `e.de` (01/01 do ano anterior) até hoje.
  - **Testado** com a cópia da API falsa (campos novos, pedidos sem transportadora e peso, 2 envios hoje), `ng serve` e Chrome headless: 17 verificações ok, sem erro de JavaScript, celular sem rolagem lateral. A planilha foi testada pelo harness do Node: 18 pendências e 2 "saíram hoje", iguais à tela. Na `2026-11-23b`, a API falsa ganhou um PUT. A gravação mandou só `{"obsRetorno": ...}`, e o texto voltou na gaveta: 18 verificações ok. Pacotes regerados em 23/11 com a `23b`. **Não testado no Protheus.**
- **23/11/2026 (2ª), pedido do usuário** (só a tela; a API continua a `2026-11-23b`):
  - **Coluna "Enviados hoje" nos Quadros:** o "card" que o usuário pediu era uma **coluna**, não o cartão de contagem. `quadroHoje()` lista os pedidos com `dataEnvio` = hoje, em qualquer etapa, com o selo da etapa (`cartao(r, true)`), e entra depois dos Enviados (`cols.splice(3, …)`). A grade passou a 6 colunas em telas largas.
  - **Todos os cartões de contagem dos Quadros filtram** ("em todos os cartões"): `cardsQuadros()` tem id, título, texto e filtro de cada um, e `e.fGlobal` guarda o id do cartão. A faixa `.filtro-ativo` diz quantos pedidos e qual cartão. Testado: os 9 cartões mostram exatamente o número que exibem.
  - **Programação:** a coluna **Não saíram** ganhou uma caixa de texto (`#kb-filtro-nao`, `fNaoSairam`, mesma busca normalizada do topo). Redesenha a tela e devolve o foco ao campo. O cabeçalho mostra "N de M · filtrado", e o cartão "Não saíram" segue com o total. Os 4 cartões da Programação viraram botões (`data-acao="ir"`): rolam até `kb-hoje`, `kb-nao`, `kb-ent` e `kb-sem` e destacam (`.destaque`).
  - Testado com a API falsa e Chrome headless: 21 verificações ok, sem erro de JavaScript, celular sem rolagem lateral. Pacotes regerados.
- **24/11/2026, pedido do usuário** (só a tela; a API continua `2026-11-23b`):
  - **"Sem CTE" nos custos de frete:** a caixa `#cf-semcte` grava a marca `SEM_CTE = 'SEM CTE'` no `ZLC_CTE`. A API já aceita, porque a regra `SEM_VALOR` só barra valor 0 sem CTE, então não houve mudança na API. Com valor, é frete pago sem CTE; com valor 0, é movimentação interna sem cobrança. A tabela mostra o selo "Sem CTE" e "sem cobrança". `r.ctes` mostra "Sem CTE". O resumo do histórico gerado pela API fica "… - CTE SEM CTE …" (cosmético).
  - **Pendência/aviso de CTE:** antes só uma cobrança tipo E contava, e o usuário lançava "Outra taxa" com texto e continuava com "falta CTE". Agora **qualquer cobrança** resolve, em `pendencias()`, no aviso da gaveta e em `pendencias_()` da planilha. Os textos mudaram para "CTE ou custo de frete". Depois de gravar uma cobrança, `atualizarForm()` refaz os avisos da gaveta.
  - **Atualização automática igual à do RX Pedidos** (`TELA-RX/painel.ts`):
    - botões no topo (`AUTO_OPCOES`), escolha guardada em `logrel-auto-min` (padrão 5);
    - `setInterval` de 15 s, `verificarAuto`, `motivoEspera` (gaveta, modal, importação, XLSX, arrastando, filtro múltiplo aberto, gravação, campo em foco);
    - resposta guardada em `auto.pendente` e aplicada quando liberar; `falhaAuto` mantém os dados;
    - `app.ts` ganhou `carregar(…, silencioso)` e `parar()` no `ngOnDestroy`;
    - preserva a rolagem da página e do `.kb-quadro`. O token já era renovado pelo REST (`token.interceptor.ts`, igual ao RX).
  - **Testado** com a API falsa (com POST de custos e registro das consultas) e Chrome headless: 15 verificações ok.
    - "Sem CTE" grava `cte: "SEM CTE"`, `valor: 0`; a pendência e o aviso somem.
    - Com o relógio da página adiantado, a tela buscou sozinha. Com pedido aberto, mostrou "aguardando: pedido aberto" e não buscou.
    - Sem erro de JavaScript.
- **24/11/2026 (2ª), ajustes visuais pedidos pelo usuário com print:**
  - a caixa "Sem CTE" saía gigante, porque herdava o `.grupo-f .campo input { width: 100% }`; agora tem regra própria (`label.check-sem-cte`, caixa de 16 px);
  - o selo da etapa (`.pill.etapa`, na gaveta e no quadro Enviados hoje) só tinha uma faixa de cor na lateral e parecia sem cor; agora é preenchido com a cor do quadro, com texto escuro (`#16202a`), que tem contraste suficiente nas 5 cores.
- **24/11/2026 (3ª):** o usuário buscou um pedido entregue e ele só aparecia na Lista completa. O quadro Entregues cortava em `DIAS_ENTREGUES` (30 dias) mesmo com a busca preenchida. Agora, com texto na busca, o corte não vale (testado com a API falsa: o pedido entregue em 07/10 aparece com a busca e some sem ela).
- **24/11/2026 (4ª):** a busca "000287" trazia também 8 pedidos cuja NF contém o número (NF 000002871…). Em `base()`, número de até 6 dígitos que é um pedido (`padStart(6, "0")`) filtra **só esse pedido** em toda a tela; outros números e textos seguem a busca normal. Na homologação o 000287 está em **Enviados** (NF 24/09, envio 13/11, sem entrega). Se o usuário não o viu nos quadros, provavelmente era a produção, ainda com a tela de 19/11, ou um entregue há mais de 30 dias, que é o corte corrigido no commit anterior.

- **24/11/2026 (5ª), pedido do usuário: melhorias nos envios** (API `2026-11-24b` + `logrel.app` + planilha):
  - **Situação na produção** (lida pela API, só leitura, antes de mexer): o indicador "6 Extravio" estava em 11 pedidos. Desses, 8 foram entregues depois, 1 foi lançado como retorno "Outros" com reenvio (002731 → 003220) e 2 ficaram em Enviados sem fim: o **000650**, desde fevereiro, e o **003050**, desde julho. Havia só 3 retornados: 002731, 004543 e 001426 (sem motivo e sem reenvio).
  - **Decisões do usuário:**
    - extravio e reembolso **na ZLH**, sem mexer na SC5;
    - em vez de mexer nos Retornados, uma **caixa "finalizado"** que encerra o pedido sem a data de entrega (por exemplo, a mercadoria foi em outro pedido);
    - a descrição do indicador "Outros" **na ZLH**, como a observação do retorno.
  - **API:** `CamposZlh()` lista as chaves que ficam na ZLH, cada uma com um `ZLH_CAMPO` próprio: `OBSRET`, `FINALIZ`, `FINMOT`, `FINDATA`, `FINPED`, `REEMB`, `REEMBVL`, `REEMBDT`, `FINOBS` e `OBSIND`.
    - O **valor cru** vai no `ZLH_OBS` (`ZlhIn`/`ZlhOut`) e o texto legível em `VALANT`/`VALNOV` (`ZlhTxt`).
    - `ValoresZlh` (GET) fica com a última linha de cada pedido + campo. `ZlhAtuais`/`ZlhFinal` dão o valor atual para as regras. `GravaZlh` substitui o `GravaObsRet`, e `ObsRetornos`/`ObsRetAtual` saíram.
    - Combos fixos `FIN_MOTIVOS`/`FIN_REEMB` (`OpcoesBox`) vão em `opcoes.motivoFinal`/`opcoes.reembolso`.
    - As regras ficam na etapa `04-regras` (`FINALIZACAO_INVALIDA`, `SEM_FINALIZADO`) e só rodam quando o corpo traz alguma chave da ZLH. A importação, que só manda campos da SC5, não passa por elas.
  - **Tela:**
    - etapa nova `fin` ("Finalizado"), depois de `ent` e antes de `env`: retorno > entrega > finalizado > envio;
    - nos Quadros fica na coluna do retorno, que passou a se chamar **"Retornados e finalizados"** (`COLUNAS_QUADRO`, `COL_RET`, ordem por `dataFim`). Sai da Programação e não entra no % no prazo;
    - cartão **Reembolsos pendentes** (extravio com reembolso vazio ou P);
    - pendências novas: `reembolso` e `descInd` (indicador "Outros" sem descrição);
    - gaveta: grupo **Finalizar sem entrega**. Marcar a caixa põe a data de hoje. Os campos ligam e desligam pelo motivo e pelo reembolso. Desmarcar limpa tudo (`FINAL`/`REEMBOLSO` no `alteracoes`, só quando o formulário traz a caixa);
    - textarea "O que aconteceu?" só com o indicador "Outros" (`ehOutros`: texto da opção começa com "Outro"). Trocar o indicador limpa a descrição;
    - Lista, XLSX (recorte "Finalizados sem entrega") e planilha Google ganharam as colunas da finalização e a descrição do indicador. O CSV da Lista passou a formatar a data do retorno, que antes saía crua;
    - `INDICA_PADRAO` ganhou `7=Outros`.
  - **Testado** com a API falsa do comunicado, copiada no scratchpad com PUT e 3 finalizados, e Edge headless: 29 verificações ok, sem erro de JavaScript, celular sem rolagem lateral. A planilha foi conferida no Node (`vm`) com a mesma API. Pacotes regerados em 24/11 17:40. **API não compilada nem testada no Protheus.**

- **25/11/2026, pedido do usuário: envios parciais** (API `2026-11-25a` + `LOGRELUPD` + `logrel.app` + planilha).
  - **O pedido:** o usuário fatura o mesmo pedido de venda em partes e precisa lançar frete e CTE de cada novo envio.
  - **Respostas do usuário:**
    - cada envio tem **uma NF própria**;
    - por envio: CTE, valor do frete, data de envio, previsão, data de entrega, tipo de material e indicador de atraso;
    - a observação é a mesma do pedido;
    - **a transportadora pode ser diferente** da do 1º faturamento;
    - a reentrega fica por pedido (proposta aceita).
  - **Desenho aprovado:**
    - o 1º envio (NF mais antiga, `nfPrincipal`) fica nos campos da SC5;
    - os seguintes ficam na **ZLE**, com `ZLE_FILIAL+ZLE_PEDIDO+ZLE_NF+ZLE_SERIE` (índice 1), `ZLE_DTENV`, `ZLE_DTPREV`, `ZLE_DTENTR`, `ZLE_TPMAT` e `ZLE_INDICA` (combos copiados de `C5_ZTPMAT`/`C5_ZINDICA` na criação), `ZLE_TRANSP` (padrão `F2_TRANSP`) e o carimbo;
    - **`ZLC_NF`** na ZLC: vazio = 1º envio.
  - **API:**
    - a consulta lê `F2_TRANSP` e monta as NFs de cada pedido (`aNfsAll`, na mesma ordem do `aPed`);
    - `EnviosPedidos`/`EnvioLote` montam `nfPrincipal` e `envios` (NFs depois da 1ª, ordenadas por emissão e número);
    - `TemTab("ZLE")`; o GET manda `temEnvios` e `temNfCusto`;
    - `CustoLote(…, lNf)` lê o `ZLC_NF` só se a coluna existe. O `GravaCusto` aceita `nf`: `NfDoPedido` confere que a NF é do pedido, e sem a coluna devolve `CAMPO_INEXISTENTE`. `ResumoCusto` mostra a NF;
    - rota nova **`POST /logistica/envios`** (`GravaEnvio`, `MapaEnvio`):
      - inclui ou altera a linha da ZLE, só com os campos do corpo;
      - regras: envio ≥ emissão da NF, entrega exige envio e entrega ≥ envio, combos do `C5_ZTPMAT`/`C5_ZINDICA`, transportadora no SA4;
      - grava o histórico na ZLH (`ZLH_CAMPO` = `ZLE_*`, título "NF x - campo").
  - **Tela:**
    - `envios()` e `envio()` montam `Reg.envs` (`Env`, com idx 0 = SC5). No `montar`, a etapa do pedido sai dos envios: ret > todos entregues > fin > algum em trânsito > fat. O prazo é o do pior envio (`RANK_PRAZO`) e o `entFinal` é a última entrega;
    - `pendencias(…, envs)` troca as pendências de envio pelas de cada NF;
    - `saiuHoje` é usado nos cartões e no quadro Enviados hoje;
    - gaveta: `enviosHtml` (`#lg-envios`, botões `envio-salvar`/`ev-hoje`, `data-envnf` no "+ Cobrança deste envio", porque `data-nf` já é do DANFE), `salvarEnvio` (manda só o que mudou), `cf-nf` no formulário da cobrança e a coluna "Envio" na tabela de custos;
    - `porEnvio()` gera um registro por envio para os Indicadores e a aba Envios do XLSX; a Lista usa o envio da NF do item (`envioDoItem`);
    - planilha: `envios_`/`envio_`, `pendencias_` por envio, `saiuNoDia_` e a aba **Envios** (`gravarEnvios_`).
  - **Testado** com a API falsa (`mock4`, 3 pedidos em 2 NFs, POST de envios e de custos) e Chrome headless: 17 verificações ok.
    - Quadros: Enviados, Entregues e Faturados conforme os envios; selo "1 de 2 envios"; pendência de envio da 2ª NF.
    - O POST de envio manda só o que mudou, e o pedido entra em Enviados hoje.
    - A cobrança vem com a NF escolhida e aparece no bloco do envio.
    - Indicadores e Lista abrem. Sem erro de JavaScript, e o celular sem rolagem lateral.
  - **Não compilado nem testado no Protheus.**
- **25/11/2026 (2ª), envios parciais conferidos na homologação** (pela API, só leitura):
  - API `2026-11-25a`, ZLE e `ZLC_NF` criados (`temEnvios`/`temNfCusto` verdadeiros);
  - 21 pedidos em 2 NFs, com `nfPrincipal` certo em todos, e nenhum gravado na ZLE ainda;
  - efeito: os 21 tinham caído em Faturados. Em 20 deles a 2ª NF é do **mesmo dia** da 1ª, ou seja, saíram juntas.
  - **Decisão do usuário:** NF seguinte sem linha na ZLE (`gravado` falso) e com a mesma `dataFat` da NF principal = **parte do 1º envio** (`Env.junto`).
    - Ela copia o principal, fica fora das pendências por envio, do `porEnvio` (entra na linha do 1º, com as NFs juntas), da linha do tempo e do select de cobrança.
    - O selo mostra "N NFs no mesmo envio".
    - Na gaveta, "Não saiu junto: registrar envio separado" (`separar`, `envio-separar`) abre o formulário; ao salvar, manda **todos** os campos preenchidos, e a linha da ZLE nasce completa.
    - Planilha: `envios_` com `junto`, aba Envios com as NFs juntas na linha do 1º.
  - Com a regra, na homologação: **20 em Entregues e 1 em Faturados** (000446, NFs de 13/02 e 20/02, parcial de verdade).
  - Testado com a API falsa (pedido com a 2ª NF do mesmo dia): fica em Entregues sem pendência; separar grava o envio completo. Sem erro de JavaScript.
- **25/11/2026 (3ª), pedido do usuário: `C5_TPFRETE` (tipo do frete) no bloco Dados do pedido** (API `2026-11-25b` + `logrel.app` + planilha).
  - Opções informadas pelo usuário: C CIF, F FOB, T por conta de terceiros, R por conta do remetente, D por conta do destinatário, S sem frete. A tela usa o `X3_CBOX` (`opcoes.tipoFrete`); a lista do usuário é a reserva (`TPFRETE_PADRAO`).
  - Grupo **COM** (só antes da NF, como transportadora, volume, espécie e pesos), porque sai na NF-e. Na API: `MapaCampos` tipo B, `ColOpc`, `TituloCampo` e a mensagem `PEDIDO_FATURADO`.
  - Tela: `CAMPO.tipoFrete`, `COMERCIAIS`, `TipoOp`. O `combo` ganhou o parâmetro `extra` (desliga com NF). Com API anterior a `2026-11-25b`, o campo fica desligado.
  - Lista, XLSX e planilha ganharam a coluna "Tipo do frete".
  - Testado com a API falsa: o campo fica em Dados do pedido com as 6 opções; editável sem NF, com o PUT `{"tipoFrete":"F"}`; travado com NF.
- **25/11/2026 (4ª), compilação na homologação: o REST da porta 10557 lê o RPO do ambiente `romulo`.**
  - O usuário compilou a `25b` no ambiente `desenvolvimento`, onde "sempre compilava o REST". O log do TDS deu sucesso, mas a API continuou `25a`, mesmo com o REST reiniciado.
  - Só mudou depois de compilar o `RESTLOGREL.tlpp` **também no `romulo`**.
  - **Na homologação, compilar a API no `romulo`**, junto com o `logrel.app`. Para conferir, use o Diagnóstico ou o GET (`versao`).
  - Conferido pela API às 09:33: `2026-11-25b`, `opcoes.tipoFrete` com as 6 opções do SX3. Nos pedidos: 2.556 C, 47 F, 37 S, 1 R, 1 D e 199 vazios; nos 223 sem NF, 118 estão vazios.
- **25/11/2026 (5ª), produção aplicada pelo usuário (patch pelo TOTVS Cloud) e conferida pela API** (só leitura):
  - API `2026-11-25b`, 4.156 pedidos em 7,2 s, nenhum campo faltando;
  - ZLE e `ZLC_NF` criados (`temEnvios`/`temNfCusto`) e `ZLH_OBS` com C 250;
  - `opcoes.tipoFrete` com as 6 opções; nos pedidos: 3.738 C, 29 F, 37 S, 10 D, 1 R e 341 vazios;
  - 24 pedidos em 2+ NFs, com `nfPrincipal` certo em todos:
    - 21 em Entregues (2ª NF do mesmo dia = junto com o 1º envio);
    - 3 em Faturados aguardando o 2º envio: **000446** (2ª NF 000000786, de 20/02), **003356** (000005665, de 23/11) e **003912** (000005599, de 18/11);
  - **o `C5_ZINDICA` da produção ainda vai só até `6=Extravio`**: falta o `7=Outros`;
  - **000650 e 003050 continuam sem finalização** (Enviados, indicador 6). O 002731 está como retorno desde 28/09.
- **25/11/2026 (6ª), pedido do usuário: aba Entregas** (só a tela; a API continua a `2026-11-25b`). O pedido foi "todos os pedidos enviados, separados por dia de entrega, igual na programação, só que na entrega".
  - `telaEntregas`/`cartaoEnt`, entre Programação e Lista. O dia é a **previsão da transportadora** (`C5_ZDTPREV`). Entram os pedidos na etapa `env` (enviados sem entrega). Os entregues hoje (`entFinal` = hoje) ficam marcados no fim da coluna de hoje.
  - Colunas: Atrasadas (previsão < hoje), hoje e 4 dias úteis (fim de semana só com pedido, como na Programação, via `diasProgramacao`), Depois e Sem previsão.
  - **Arrastar** (`data-arrasta-ent` → `data-dia-ent`, `arrastoEnt` separa da Programação) grava só a `dataPrevisao` (`prever`). Recusa um dia antes do envio. Só os dias recebem o cartão.
  - Botões: **Entregue** grava hoje (`dataNovaEntrega` na reentrega). **Desfazer** (`desfazer-ent`) só para a entrega gravada hoje.
  - Cartões do topo: previstas para hoje, atrasadas, em trânsito e sem previsão.
  - O card "Entregas previstas para hoje" da Programação continua lá.
  - Testado com a API falsa e Edge headless: 14 verificações ok, sem erro de JavaScript, celular sem rolagem lateral da página. Pacotes regerados em 25/11. **Não testado no Protheus.**

- **02/12/2026, pedido do usuário: ordem e filtro por coluna na Programação e nas Entregas + Observação iFood** (API `2026-12-02a` + `logrel.app` + planilha).
  - **Ordem e filtro por coluna** ("igual ao que temos na aba Quadros, por card"): cada coluna das duas abas tem o seletor de ordem e o filtro "Mostrar todos / Com informação faltando / cada pendência", com contagem, como nos Quadros.
    - `ORD_KB` (opções por tipo de coluna: `p-nao`, `p-dia`, `p-depois`, `p-sem`, `e-atr`, `e-dia`, `e-depois`, `e-sem`). A **1ª opção é a ordem que a coluna já tinha**; todas têm "Emissão: mais novos primeiro" e "mais antigos primeiro", e as das Entregas têm também envio e previsão. Data vazia vai para o fim (`porData`).
    - Chave da coluna = tipo, e nos dias `tipo:hoje` ou `tipo:AAAA-MM-DD` (cada dia com a sua escolha). A ordem fica no navegador (`logrel-ord-kb`; dias que passaram saem ao abrir); o filtro não é guardado, como o dos Quadros.
    - `colKb()` aplica as duas; `selPend()` monta o filtro e agora é usado também pelos Quadros (sem mudança visível). A coluna de hoje das Entregas mantém os entregues hoje no fim, em qualquer ordem. O "Não saíram" mantém a caixa de texto, e as duas filtragens se somam. "Sem programação" volta ao limite de 60 ao trocar a ordem ou o filtro.
    - `desenhar()` preserva a rolagem lateral do kanban na mesma aba (`telaDesenhada`). **Não pôr `data-tela` no conteúdo**: o clique usa `closest('[data-tela]')` para as abas e todo clique virava troca de aba (achado no teste).
  - **Observação iFood** (`obsIfood`): texto livre em **todos os pedidos**, no grupo **Envio e entrega** da gaveta, logo abaixo das observações da entrega. Escolha do usuário: **na ZLH**, como as outras observações (`CamposZlh`: `ZLH_CAMPO = OBSIFOOD`, tipo M, até o tamanho do `ZLH_OBS`, C 250). Nada para criar no dicionário. Sem regra.
    - Aparece também nos cartões da Programação e das Entregas ("iFood: …", `obsKb`), na busca, na Lista, no Exportar XLSX (aba Pedidos) e na **planilha Google** (aba Pedidos, depois de "Observações da entrega"; pedido do usuário).
    - Com API anterior à `2026-12-02a`, o campo fica desligado (`semIfood`), sem desligar as outras observações da ZLH.
  - Testado com a API falsa (`mock5` com a data de hoje, a versão `2026-12-02a` e `obsIfood`) e Chrome headless: 28 verificações ok (filtros dos Quadros sem regressão; 9 colunas com ordem em cada aba; ordem padrão igual à de antes; emissão nova/antiga; ordem guardada; filtro com "filtrado de"; rolagem lateral mantida; entregues hoje no fim; gaveta com o campo e PUT só com `{"obsIfood": …}`; coluna na Lista; celular sem rolagem lateral; sem erro de JavaScript). A planilha só passou pelo `node --check`. Pacotes regerados em 02/12. **Não testado no Protheus.**

- **02/12/2026 (2ª), pedido do usuário: tela de rastreamento em outro menu** (API `2026-12-02b`; a tela é o repositório **LOGRASTRO**).
  - Rota nova `GET /logistica/rastreio` (`getVsLogRastreio`, `Rastreio`, `TermoBusca`, `TipoBusca`, `Digitos`, `LocalizaPedidos`, `PedidoRastreio`) e as constantes `LG_RAST_DIAS` (60) e `LG_RAST_MAX` (50).
  - O `ConsultaPedidos` ganhou `cgc` no pedido (`A1_CGC`/`A2_CGC` do cliente do pedido) e `residuo` (`C6_BLQ = 'R'`) e `cfop` (`C6_CF`) no item. Para a tela da logística são chaves a mais, sem mudança de comportamento: o `logrel.app` não precisa ser regerado.
  - As regras de etapa e prazo foram **copiadas** para o `app/src/app/regras.ts` do LOGRASTRO. Se mudarem aqui (`montar()`, `envios()`, `envio()` do `painel.ts`), mudar lá também.
  - O `IDEIAS-RASTREIO.md` (proposta da manhã de 02/12) saiu daqui: as decisões estão no CLAUDE.md do LOGRASTRO.
  - **Não compilado nem testado no Protheus.** A tela foi testada com uma API falsa (ver o LOGRASTRO).

- **06/12/2026, pedido do usuário: rastreio e lista de produtos só com o que a logística acompanha** (API `2026-12-06a`, só o `RESTLOGREL.tlpp`; telas sem mudança).
  - **Rastreio** (`LocalizaPedidos`): a busca passou a exigir um item (sem x923) com TES de saída que movimenta estoque em pedido normal, TES 610 (`LG_TES_INCLUI`) ou o pedido com envio lançado (`C5_ZDTENV`), como o GET da logística. Decisões do usuário: (1) pedido **sem NF** com TES sem estoque também some (serviço 560, simples faturamento 550 antes da NF); (2) pedido com envio lançado continua aparecendo, igual ao LOGREL; (3) **devolução** (`C5_TIPO = 'D'`) continua aparecendo, com qualquer TES.
  - Levantamento na homologação antes da mudança (só leitura, 06/12): 589 pedidos com NF apareciam só no rastreio (534 da TES 550, 19 da 560, 14 da 523, 17 devoluções 70x, 5 outros) e 188 sem NF com TES sem estoque estavam nos Previstos do LOGREL (179 da 560). 226 pedidos com NF e TES sem estoque estão no LOGREL por terem envio lançado (515: 55, 608: 12, 695: 8…). O `F4_ESTOQUE` dessas TES não foi conferido (a API não devolve); vale olhar a **515** no Configurador.
  - **Produtos e embalagens** (pedido do usuário: "o que for serviço, que não movimenta estoque, não precisa mostrar"): `ProdVendidos` só conta venda com TES que movimenta estoque em pedido normal (ou 610); produto só na ZLV continua na lista. `ProdHistorico` ignora as linhas de serviço (pedido com 1 produto + serviço passa a contar como "um produto só").
  - **Cotação pelo pedido:** os `itens` do `/cotacao/pedido` só levam os itens que movimentam estoque (serviço não vira "sem embalagem" na carga). O valor da nota não mudou.
  - Cada item do `ConsultaPedidos` ganhou `movEstoque` (`F4_TIPO = 'S'` e `F4_ESTOQUE = 'S'`, ou TES do `LG_TES_INCLUI`). Fica fora da lista fechada do rastreio. A tela da logística ignora a chave.
  - **Não compilado nem testado no Protheus.** Compilar no `romulo` (homologação) e conferir: rastreio do 005037 (TES 550) e do 005044 (TES 560) sem resultado; um pedido de devolução (70x) ainda aparece; a aba Produtos sem os itens de serviço; cotação de um pedido com item de serviço.

- **06/12/2026 (2ª), pedido do usuário: embalagens em massa por planilha** (só a tela; a API continua a `2026-12-06a`). Escolha do usuário: **colar do Excel e CSV** bastam (sem leitura de `.xlsx`).
  - Botão **Importar embalagens** na aba Produtos e embalagens (o "Importar planilha" do topo continua sendo o dos pedidos). Janela própria do módulo (`#pr-imp` em `produtos.ts`; leitura, conferência e CSVs em `produtos-imp.ts`; `lerTabela`, `lerArquivo`, `numBR`, `baixar` e `celulaCsv` reaproveitados do `importar.ts`).
  - **Uma linha por volume**: produto com a base em outro volume = duas linhas com o mesmo código. Colunas pelo título: Produto, Volume (descrição), Altura, Largura, Comprimento (cm), Peso bruto (kg), Unidades por volume (vazio = 1) e Espécie (maiúsculas, até 10 letras). "Descrição do produto" é ignorada. Sem a linha de títulos ou sem as obrigatórias (produto, medidas, peso), a tela diz quais faltam.
  - Mesmas regras do editor: medidas de 0,1 a 9999, peso maior que 0, unidades inteiras de 1 a 9999, até 9 volumes; descrição do volume cortada em 40 letras (com aviso). Código só com números perdido pelo Excel (sem zeros à esquerda) é achado na lista quando há um só candidato (com aviso).
  - **Prévia** por produto: Novo, Troca a embalagem (mostra a de hoje), Sem alteração, Sem medidas e Com erro, com filtros (Todos, Para gravar, Com problema) e "Baixar prévia (CSV)". Produto fora da lista da aba (sem venda no período) vai com aviso; a API confere se existe na SB1.
  - **Gravação**: o mesmo `POST /logistica/produtos`, um produto por vez, só Novo e Troca. A embalagem do produto é **substituída** pela da planilha. Linha sem medidas é ignorada e **a importação nunca apaga embalagem**. Resultado por produto (Gravado/Falhou com a mensagem da API), "Baixar resultado (CSV)" e aviso no topo da aba; a tabela atualiza na hora (produto fora da lista faz uma nova consulta).
  - Downloads: **modelo** com os produtos vendidos sem embalagem (mais vendidos primeiro, unidades = 1) e **as embalagens cadastradas** (uma linha por volume, no formato da importação, para corrigir e subir de volta).
  - Com a janela aberta, a atualização automática espera (`ocupado()`); Esc fecha (menos durante a gravação).
  - Testado com a API falsa (`mock.cjs` da aba Produtos, scratchpad) e Chrome headless: **29 verificações ok** (modelo e cadastradas, títulos faltando, as 5 situações, linha vazia ignorada, sem código, filtro, POST só dos novos/troca com os números certos, falha 404 com a mensagem, tabela e aviso atualizados, CSV Windows-1252 com `;`, Esc, celular sem rolagem lateral, sem erro de JavaScript). Pacotes regerados em 06/12. **Não testado no Protheus.**

- **06/12/2026 (3ª), pedido do usuário: card "Entregues na Jamef"** (API `2026-12-06b`, `JOB/JAMEFENT.prw` novo, `logrel.app`). Proposta do usuário: o job consulta a Jamef, mas **não preenche a entrega sozinho**: "um card novo onde aparece os pedidos entregues e só sair do card quando tiver uma ação da logística". Decisões: Schedule na **produção**; na **homologação** (sem Schedule) o plano B é o botão **Verificar agora** da tela; ocorrências da Jamef ficam para depois; **sem tabela nova, tudo na ZLH**.
  - **Job `JOB/JAMEFENT.prw`** (AdvPL global, para o Schedule e a API chamarem o mesmo código):
    - `U_JAMEFENT` (Schedule com `SchedDef`, ou menu com `FWMsgRun` + `Aviso`), até `JE_MAXJOB` 300 consultas por execução, sem o intervalo;
    - `U_JAMEFENL(jPar)`: o lote (com `LockByName` por empresa+filial, `EM_USO` se outro estiver rodando); `U_JAMEFENI()`: a última verificação e quando libera a próxima.
    - **Quem é consultado:** 1º envio (SC5) com `C5_ZDTENV` nos últimos 60 dias (`JE_DIAS`), sem a entrega final, sem retorno, não finalizado, NF mais antiga do pedido, Jamef no `C5_TRANSP` ou no `F2_TRANSP`; envios seguintes da ZLE sem `ZLE_DTENTR` e com `ZLE_TRANSP` da Jamef. Pula a NF cuja última linha `JMENT` é D ou X. Ordem fixa (envio + pedido + NF + série) para o cursor dos lotes.
    - **Entrega** = 1º evento "ENTREGA REALIZADA"; sem ele, o 1º com `codigoOcorrencia` 01 ou "DOCUMENTO ASSINADO". Chama o `U_JAMEFRAS` (`JAMEFAPI.tlpp`, repositório Rastreamento-JAMEF).
    - **Limite da Jamef:** 2,1 s entre consultas; num 429 espera 5 s e tenta uma vez; no 2º 429 ou em 3 falhas seguidas, para.
    - **Linha `JMENT` na ZLH** (uma por NF): `ZLH_ACAO` I, `ZLH_ORIGEM` **4** (Jamef automático), `ZLH_USUARI` "JAMEF (automatico)", `ZLH_OBS` = `D|NF|SERIE|AAAAMMDD|HH:MM|EVENTO`. A logística grava `C|NF|SERIE|AAAAMMDD` (confirmou) ou `X|NF|SERIE|motivo` (descartou: a NF **não volta** ao card), origem 1. Vale a linha mais recente de cada pedido+NF+série.
    - **Execução concluída** = linha `JMEXEC` com `ZLH_PEDIDO` vazio e `ZLH_OBS` = `origem|consultas|entregas` (origem 4 = Schedule, 1 = tela/menu). Só é gravada quando a rodada vai até o fim; uma rodada interrompida não trava a próxima.
  - **API `2026-12-06b`:**
    - GET `/logistica/pedidos`: `jamefVerif` (`ativo`, `intervalo`, `ultimaEm`, `ultimaPor`, `ultimaResumo`, `ultimaOrigem`, `liberaEm`) e, em cada pedido, `entregaJamef` = NFs **pendentes** (`EntregasJamef`, etapa `02g-jamef`): última linha D e o envio ainda sem entrega. Lançar a data pela gaveta resolve sozinho.
    - `POST /logistica/jamef/verificar` `{cursor, totais}` (`JmVerificar`): um lote de 15 (`LG_JM_LOTE`). No 1º lote (cursor vazio) vale o intervalo de **120 min** (`JE_INTERV`) desde a última execução concluída. Recusas de negócio voltam **200 com `ok: false`** e `codigo`: `INTERVALO` (com `liberaEm`), `EM_USO`, `SEM_JAMEF`, `SEM_ZLH`, `SEM_CAMPOS`, `SEM_TRANSP`, `ERRO`. 501 `JAMEFENT_NAO_COMPILADO` sem o job.
    - `POST /logistica/jamef/entrega` `{recno, nf, serie, acao: confirmar|descartar, data, motivo}` (`JmEntrega`): só NF que está no card (409 `FORA_DO_CARD`). **Confirmar:** data não vazia, não futura, não antes do envio; NF principal grava `C5_ZNDENT` (reentrega Sim) ou `C5_ZDTENTR` (409 `JA_ENTREGUE` se já tem), NF seguinte grava `ZLE_DTENTR`; histórico normal + linha C. **Descartar:** motivo obrigatório (até 200 letras, uma linha) e linha X. Responde o pedido como o GET.
  - **Tela:** card **Entregues na Jamef** nos Quadros (antes das colunas) e nas Entregas (depois do resumo), com o cartão de contagem que filtra; tabela com pedido, cliente, destino, NF ("envio seguinte"), envio, previsão, a entrega da Jamef ("antes do envio" / "N d depois da previsão") e os botões **Confirmar** (janela com a data da Jamef já preenchida), **Ver na Jamef** (a janela do rastreio) e **Descartar** (motivo). Selo "Jamef: entregue dd/mm" nos cartões. Linha da última verificação e **Verificar agora** (lotes até o fim, com progresso e **Parar**; desligado até `liberaEm`). Histórico: origem 4 = "Jamef automático".
  - Testado com a API falsa (`jm/mock06.cjs`, 4 pedidos com a Jamef: principal, reentrega, 2ª NF e um que entra no 1º lote) e Chrome headless: **33 verificações ok** (card e contagem, selos, filtro, confirmar com data e recusa antes do envio, reentrega, descartar com motivo, Esc, Ver na Jamef, gaveta, 2 lotes com cursor e totais, aviso de conclusão, botão desligado até liberar, aba Entregas, histórico, celular sem rolagem lateral, sem erro de JavaScript). Pacotes regerados em 06/12. **Não compilado nem testado no Protheus.**
  - **Schedule na produção** (depois de passar na homologação): rotina `JAMEFENT` (`U_JAMEFENT`), empresa 01 e cada filial com envios da Jamef, sugestão 08:00, 12:00 e 17:00 em dias úteis. Opcional: pôr `4=Jamef automatico` no combo do `ZLH_ORIGEM` (a tela já mostra o texto sem isso).
- **06/12/2026 (4ª), 1º teste na homologação e pedido do usuário** (API igual, `2026-12-06b`; `JAMEFENT.prw`, `logrel.app` e o LOGRASTRO):
  - **Resultado do teste** (pela API, depois de o usuário compilar): 1ª verificação pela tela às 10:50 = 70 consultas, **50 entregas**, todas de NF principal, nenhuma antes do envio. 39 com "ENTREGA REALIZADA NORMALMENTE" e 11 com **"INFORMADO REALIZACAO ENTREGA (AGENTE)"** (redespacho). Recusas do `/jamef/entrega` com o status certo (400 ação, NF, data futura, data antes do envio, sem motivo; 404 recno; 409 fora do card). Confirmado o **004993** (NF 5805/3, 02/12, a data foi para o `C5_ZDTENTR` com histórico) e descartado o **004936** (NF 5781/3, motivo de teste: a Jamef mandou "informado" 11:11 e depois "entrega na rota de realização" 11:40). O card foi de 50 para 48 e a repetição da ação deu 409.
  - **Erro achado:** **Verificar agora** dentro do intervalo de 2 h dava **500 sem mensagem**. Causa: `Break` sem objeto no `Lote` do job (a mesma armadilha do REST TLPP do TOTVS Cloud anotada nas Rotas). Trocado pelo `Do While .T.` de uma volta com `Exit` (o `Linhas` também). **Não usar `Break` sem objeto no job.**
  - **Regra da data de entrega da Jamef** (o job e a janela "Ver na Jamef" discordavam no 004155: card 30/11 15:00, janela "Entregue em 05/12 às 12:11, 1 dia depois da previsão"). No redespacho o agente informa o dia da entrega com "INFORMADO REALIZACAO ENTREGA (AGENTE)", às vezes duas vezes (004155: 30/11 e 02/12), e o "DOCUMENTO ASSINADO (AGENTE)" chega dias depois. **Regra única** (job `Entrega()`, `eventoEntregaJm` no `painel.ts` e no `rastreio.ts` do LOGRASTRO): o **último** "ENTREGA REALIZADA" ou "INFORMADO REALIZACAO ENTREGA"; sem eles, o 1º "DOCUMENTO ASSINADO" (ou código 01 no job). O texto do evento do agente na janela é "Entrega informada pelo agente". As linhas D gravadas antes da regra nova não mudam (004155 continua 30/11 no card; a logística acerta a data no Confirmar).
  - **Pedido do usuário (com print da coluna Pedidos entregues): o card virou uma coluna** no mesmo desenho dos Quadros (`quadroJamef`, `cartaoJm`, cor `COR_JM`), no lugar do quadro largo com tabela. Nos Quadros fica **antes dos Entregues** (grade de 7 colunas em tela larga, `.quadros.com-jm`) e segue os cartões do topo que filtram; nas **Entregas** é a **1ª coluna do kanban**, com o cartão do topo "Entregues na Jamef" (rola até a coluna). Cabeçalho: total, "Verificado dd/mm às hh:mm", **Verificar agora**/Parar, progresso e a ordem (entrega na Jamef antigas/recentes, envio, pedido; guardada em `logrel-jm-ord`). Cartão (`article`, porque tem botões dentro): pedido, material, Reentrega/Envio seguinte, "N d depois da previsão" ou "Antes do envio", cliente, cidade e NF, envio e previsão, "✓ Jamef: entregue dd/mm às hh:mm" (com "(agente)" no redespacho) e **Confirmar / Ver na Jamef / Descartar**. Clique no cartão abre a gaveta.
  - **Janela "Ver na Jamef"** (print do usuário): o botão do comprovante passava por cima do "Tipo" (CTE), porque o `.btn` não quebra linha e a grade tem coluna de 150 px. Agora "Ver comprovante" (texto completo no `title`), célula com `min-width: 0` e o botão quebra dentro dela. Conferido em 1440, 900 e 390 px. No LOGRASTRO não acontece (coluna de 220 px e `btn mini`).
  - **2º teste (06/12 18:20):** o usuário compilou e rodou **Verificar agora** às 18:17 (20 consultas, nenhuma entrega nova, concluída). Mas o POST `/jamef/verificar` dentro do intervalo **ainda deu 500 sem `X-Erro`**. O fonte do repositório não tem mais `Break` solto nem outro caminho que derrube a thread: provável que o REST (porta 10557, RPO do `romulo`) ainda rode o `JAMEFENT` antigo. Para tirar a dúvida, o job ganhou **`JE_VERSAO`** (`2026-12-06c`), que vai em `jamefVerif.versaoJob` no GET e na resposta do verificar, e o **Diagnóstico** da tela mostra "Versao do job da Jamef (JAMEFENT) no REST" (anterior = "(anterior a 2026-12-06c)"). **Subir o `JE_VERSAO` a cada mudança no job.**
  - **3º teste (06/12 18:24), depois de compilar no `romulo`: aprovado na homologação.** GET com `versaoJob` `2026-12-06c`; o verificar dentro do intervalo responde **200 `ok: false` `INTERVALO`** ("A proxima fica liberada as 20:17", `liberaEm`), em 0,2 s. **Confirmar pela tela dentro do Protheus funcionou:** 6 NFs confirmadas pelo usuário (003796, 004155, 004458, 004572, 004631, 004632), cada uma com a data no `C5_ZDTENTR` e as linhas de histórico com o usuário certo; a coluna foi de 50 para 42. O 004155 foi confirmado com 30/11 (a linha D antiga); pela regra nova a Jamef daria 02/12. **Era o REST lendo o RPO do `romulo` de novo** (a compilação anterior não tinha ido para lá). Falta na homologação: Schedule não existe (só pela tela). Próximo: produção.
  - **Produção aplicada pelo usuário em 06/12 e conferida pela API (só leitura, 18:40):** API `2026-12-06b`, job `2026-12-06c`, nenhum campo faltando, 4.290 pedidos (GET em ~5 s; a 1ª chamada levou 10,6 s), `temCustos`/`temEnvios` verdadeiros, ZLV criada (`/produtos` com 687 produtos em 1,5 s), Jamef ativa (SA4 000027, 000028 e 000014), `/rastreio` ok. O login de produção da Jamef funciona (rastreio de 2 NFs: 003720 em transferência; **003955** NF 5728/3 com "ENTREGA REALIZADA NORMALMENTE" em 04/12, que deve entrar na coluna). **Nenhuma verificação ainda** (`jamefVerif.ultimaEm` vazio): cerca de 74 envios da Jamef dos últimos 60 dias sem entrega esperando a 1ª rodada (Schedule ou Verificar agora). Não disparei o verificar pela API (grava na ZLH da produção).
  - **Cadastro do Schedule na produção (06/12):** agendamento **000028**, processo `U_JAMEFENT`, habilitado; periodicidade **Diária**, frequência "5 - Hora", execução **das 08:00 até 19:00**, recorrência Sim, resetar as horas Não, descartar tarefas atrasadas **Sim** (trocado pelo usuário a pedido); 1ª execução 06/12 18:45. Na tela é "Frequência Sim, Hora, 5" = a cada 5 h. "Resetar as horas" (ajuda da tela): Sim = ao virar o dia segue o horário inicial; Não = soma a partir da última execução, respeitando o intervalo das 08:00 às 19:00. Sugerido Sim, para rodar sempre às 08:00, 13:00 e 18:00. Uma execução por filial de cada vez (`LockByName`); NF já na coluna (D) ou descartada (X) não é consultada de novo. Conferir pelos `JMEXEC` em 07/12 os horários reais das rodadas.
  - **07/12 08:00 (2ª rodada do Schedule, conferida pela API):** concluída às 08:04 com **57 consultas** (as 74 de ontem menos as 17 já na coluna) e **0 entregas novas** (normal: domingo e começo da manhã de segunda). As 17 de ontem seguem na coluna esperando a logística. Daqui em diante 08:00 → 13:00 → 18:00 (18:00 + 5 h cai fora da janela e volta para as 08:00).
  - **Schedule na produção cadastrado pelo usuário em 06/12 (~18:44) e 1ª rodada acompanhada pela API (só leitura):** concluída às 18:50 (cerca de 6 min) com **74 consultas e 17 entregas** (`JMEXEC` origem 4, "JAMEF (automatico)"; `liberaEm` 20:50 para a tela). As NFs entraram na coluna já durante a rodada (5 às 18:46, 16 às 18:48). 14 com "ENTREGA REALIZADA NORMALMENTE" e 3 do agente; nenhuma antes do envio, todas NF principal; 7 depois da previsão da logística (003955 4 d, 004550 5 d). **A regra nova do agente valeu:** o 004155 entrou com **02/12 17:00** (o último "informado"), e não 30/11.
  - Testado com a API falsa (`jm/mock06.cjs`) e Chrome headless: **38 verificações ok** (as 33 de antes + posição da coluna, botões no cartão, ordem lembrada, 7 colunas em tela larga, 1ª coluna e cartão do topo nas Entregas). Pacotes do LOGREL e do LOGRASTRO regerados em 06/12.
- **07/12/2026: 401 em todas as chamadas na homologação depois da atualização do Protheus** (relato do usuário: LOGREL e PCPREL não abriam; Diagnóstico com "ERPTOKEN presente: nao"; reiniciar os serviços não resolveu; produção normal).
  - Conferido pela API (só leitura): o REST da homologação responde 200 com Basic e com Bearer de um token pedido a ele mesmo. O problema era só o token da sessão chegando à tela.
  - **Causa (protheus-lib-core 21.1.4):** com `fw-cookies-enabled` = 1 no sessionStorage (login por cookie, ligado pela atualização), o `loadAppConfig` chama `checkAuthStatus` → `retainErpToken`, que **tira o `ERPTOKEN` do sessionStorage** e guarda só dentro do `ProCheckSecurityService`. O `ProAuthService.token` fica vazio, o `ProAuthInteceptor` não põe Bearer e conta com um cookie HttpOnly da porta do webapp, que não vai para o REST em outra porta (URL absoluta, CORS `*`) → 401.
  - **Correção na tela:** `src/sessao-protheus.ts`, importado **primeiro** no `main.ts`, remove `fw-cookies-enabled` antes de a lib ler: ela volta ao Bearer com o `ERPTOKEN` (renovação pelo `token.interceptor.ts`). O Diagnóstico ganhou "ERPTOKEN na abertura da tela" e "Login por cookie do Protheus (fw-cookies-enabled)". Mesma correção no PCPREL (RX-Pedidos). **O LOGRASTRO (mesma lib) ainda não tem**; a produção vai precisar quando for atualizada.
  - Pacotes de homologação e produção de 07/12. **Confirmado pelo usuário em 07/12: as telas voltaram a funcionar na homologação.** Se um dia voltar o 401, olhar no Diagnóstico o "ERPTOKEN na abertura da tela" (se vier "nao", a atualização deixou de mandar o token).

- **08/12/2026, relato do usuário: busca por NF sem os zeros não achava** (só a tela; a API não muda).
  - Causa: a regra de 24/11 ("número de até 6 dígitos que é um pedido = só esse pedido") tomava "5793" como o pedido 005793 e a NF 000005793 nunca aparecia. Números de pedido e de NF estão na mesma faixa: na produção, **2.914 das 4.100 NFs** do GET não eram achadas pelo número curto.
  - Agora (`buscaNumero` no `painel.ts`): busca só com números (até 9 dígitos) traz os pedidos com esse número **e** os pedidos com uma NF desse número, sem contar os zeros à esquerda ("5988", "005988" e "000005988" acham a NF 000005988). Sem nenhum dos dois, vale a busca por trecho de antes. O caso do 000287 (NF 000002871 de outro pedido) continua resolvido, porque a NF tem de ser igual, não conter.
  - Conferido com o GET da produção (só leitura) e a mesma regra em Node. Pacotes regerados em 08/12. **Não testado no Protheus.**
- **08/12/2026, pedido 004555 não aparece na tela** (verificado pela API da produção, só leitura; nada mudado):
  - O 004555 é **remessa por conta e ordem** (TES 612, CFOP 6923) para o INSTITUTO SAUDE E CIDADANIA (Parnaíba/PI), da venda à ordem **004554** (TES 523, WEDO). A regra "Fora sempre" de 13/11 tira o x923 do GET, do rastreio, da cotação e dos produtos.
  - Mas é o 004555 que tem os dados do transporte: Jamef, saída programada, espécie e frete não destacado R$ 1.595; o 004554 está sem transportadora. Os pares antigos (000189 venda × 000188 e 000190 remessa) também têm a transportadora e o CTE na **remessa**. Ou seja, a premissa de 13/11 ("o transporte sai em outro pedido") não vale para estes casos.
  - **Decisão do usuário (08/12):** "a TES 612 movimenta estoque e a 523 não… vamos ter que fazer esse ajuste". API **`2026-12-08a`** (só o `RESTLOGREL.tlpp`; telas sem mudança):
    - `LG_TES_EXCLUI` (`'523'`) e `TesFora()` no lugar de todo filtro x923: GET `/logistica/pedidos` (`C6_TES NOT IN`), rastreio (`LocalizaPedidos` e `PedidoRastreio`), cotação pelo pedido (valor e itens), `ProdVendidos` e `ProdHistorico`.
    - A remessa 612 entra pelas regras normais: sem NF nos Previstos; com NF pela TES com estoque em pedido normal. A venda à ordem some sempre, mesmo com envio lançado (o 000189 tinha envio importado da planilha; o envio de verdade está no 000190).
    - A `/busca` continua sem filtro nenhum.
    - Efeito esperado na produção: saem o 004554 e o 000189; entram o 004555 e as remessas 612 (13 eram conhecidas em 19/11, entre elas 000188 e 000190).
    - **Compilada pelo usuário na homologação em 08/12 e conferida pela API (só leitura):** `2026-12-08a`, 4.425 pedidos, nenhum item da TES 523 no GET; 004555, 000188 e 000190 na tela; 004554 e 000189 fora; 16 pedidos com remessa x923 (000143, 000169, 000188, 000190, 000193, 000196, 000199, 000201, 000203, 000205, 001507, 001905, 002271, 002565, 004229, 004555). Rastreio "4555" acha o 004555 (e o 003687, pela NF 4555); "4554" não acha nada. Falta a produção.
- **08/12/2026 (2ª), pedido do usuário: Indicadores** (só a tela):
  - **Custo do CTE × frete cobrado no pedido** com o valor **sempre visível** em cima de cada coluna (antes só no `data-tip`, passando o mouse). O `G.colunas` ganhou o parâmetro opcional `rotulos` (só colunas agrupadas): texto deitado se cabe na largura da coluna, senão de pé (girado), e o topo do desenho cresce para caber. A margem esquerda passou a seguir o maior texto do eixo (o "R$ 2.000.000" era cortado). O `graficos.ts` deixou de ser igual ao do PCPREL.
  - Gráfico novo **Custo do CTE × frete cobrado no pedido · acumulado no ano**, logo abaixo: soma corrida mês a mês que recomeça em janeiro, os mesmos pedidos com CTE e as mesmas contas do mensal, valores à vista; o subtítulo traz o total de cada ano e a diferença (sobra/falta).
  - **Na mesma data, pedido do usuário: o acumulado virou PIZZA** ("de um lado o pago e do outro o recebido do ano todo até agora"). Cartão **Recebido × pago no ano · AAAA**: ano atual (`this.hoje`), pela data do envio, só pedidos com CTE, respeitando os filtros da tela. `G.pizza` novo (sem furo; valor e % escritos na fatia com a cor de texto de maior contraste, `corTexto`; fatia fina só na legenda) + legenda com valores e a linha "Sobra/Falta R$ X · o recebido cobre N% do pago". As colunas acumuladas saíram. Homologação: recebido R$ 1.239.210 (43%) × pago R$ 1.649.056 (57%), falta R$ 409.846.
  - Testado com a API da homologação (`ng serve` com proxy, Chrome headless com POST/PUT bloqueados): 24 rótulos em cada gráfico, acumulado de dez/26 = total do ano (R$ 1.239.210 × R$ 1.649.056), sem erro de JavaScript, sem rolagem lateral. No celular os rótulos ficam pequenos (o desenho tem 1400 de largura). Pacotes regerados em 08/12.

- **09/12/2026, pedido do usuário: número da NF em destaque em todos os cartões** (só a tela; API sem mudança): o selo azul `pill mat` "NF …" da Programação virou o padrão. `pillNf(notas)` monta o selo e ele fica logo depois do número do pedido nos cartões dos **Quadros** (`cartao`, inclusive Enviados hoje), da **Programação** (`cartaoKb`, também nas entregas previstas para hoje), das **Entregas** (`cartaoEnt`) e da coluna **Entregues na Jamef** (`cartaoJm`, NF sem zeros/série). O NF que estava no texto saiu desses cartões: nos Faturados a linha virou "Faturado dd/mm (há N d)", na Programação "Emitido … · Faturado dd/mm", nas Entregas saiu de "un · vol" e na Jamef saiu da linha da cidade. Sem NF: "Sem NF" cinza só na Programação, como antes. Testado com a API falsa (`mock5` com data de hoje) e Chrome headless: Quadros 31 de 41 cartões com o selo, Programação 11 de 21, Entregas 9 de 9, nenhum "NF" fora do selo, sem erro de JavaScript. Pacotes regerados em 09/12. **Compilado pelo usuário na homologação e na produção em 09/12 e aprovado.**

## Pendências
- **08/12/2026 (`2026-12-08a`, venda à ordem fora e remessa 612 dentro):** compilar o `RESTLOGREL.tlpp` na homologação (`romulo`) e depois na produção. Conferir: 004555 nos Previstos, 004554 fora, rastreio do 004555 achado e do 004554 sem resultado. Homologação compilada e conferida (ver 08/12). Subir o `logrel.app` de 08/12 (busca por NF sem zeros + valores no gráfico do CTE + acumulado no ano) na homologação e depois, com a API, na produção. Os comentários "sem x923" do `rastreio.service.ts` do LOGRASTRO ficaram desatualizados (só comentário).
- **Login por cookie (07/12):** homologação ok (confirmado pelo usuário). Levar os pacotes de produção de 07/12 (com a correção) **antes** de aplicar a atualização do Protheus na produção, junto com o LOGRASTRO.
- **06/12/2026 (4ª): produção no ar** (`06b` + job `06c`; Schedule `JAMEFENT` cadastrado, 1ª rodada às 18:50 com 17 entregas na coluna). Falta: a logística confirmar/descartar as 17; conferir no LOGRASTRO o menu e a tela de produção; portal do Pi (`/rastreio`): marcar no `/admin` quem vê (`logistica:rastreio`, `logistica:ver-valores`).
- **06/12/2026 (2ª):** subir o `logrel.app` de 06/12 (importar embalagens por planilha) na homologação e conferir com uma planilha pequena antes de usar na produção.
- **06/12/2026 (`2026-12-06a`):** compilar o `RESTLOGREL.tlpp` no `romulo` e conferir (ver a seção de 06/12). Na produção, compilar a `06a` no lugar da `04b`: ela inclui tudo da `04b`.
- **04/12/2026 (produtos e embalagens, `2026-12-04b`):** na homologação, (1) compilar o `LOGRELUPD.prw` e rodar o `U_LOGRELUPD`, opção **Tabelas** (cria a **ZLV**), e sair e entrar no Protheus; (2) compilar o `RESTLOGREL.tlpp` `2026-12-04b` no ambiente `romulo`; (3) subir o `logrel.app` e o `lograstro.app` de 04/12. Conferir na homologação: GET `/produtos` (tempo, histórico batendo com pedidos de um produto só), gravar e apagar uma embalagem, cotação de um pedido com todos os produtos cadastrados. Depois a produção. A previsão de entrega (`04a`) já vai junto.
- **04/12/2026 (previsão de entrega):** `2026-12-04a` compilada e testada na homologação. Falta a produção (`RESTLOGREL.tlpp` `2026-12-04a` + `lograstro.app`). A tela da logística não muda.
- **04/12/2026 (cores da Jamef):** subir o `logrel.app` de 04/12 (homologação e produção). A API não muda; precisa da `2026-12-03d` para o botão aparecer.
- **03/12/2026 (botão Jamef na gaveta):** compilar o `RESTLOGREL.tlpp` `2026-12-03d`, que já inclui a `03c`, e subir o `logrel.app` e o `lograstro.app` novos. Sem a `03d`, a tela da logística só não mostra o botão.
- **03/12/2026 (cotação Jamef):** compilar o `RESTLOGREL.tlpp` `2026-12-03c`, que já inclui a `03b`, com o `JAMEFAPI.tlpp` novo (`U_JAMEFCOT`/`U_JAMEFFIL`) e o `lograstro.app` com a aba de cotação. A tela da logística não muda.
- **03/12/2026 (Jamef):** compilar o `RESTLOGREL.tlpp` `2026-12-03b` (a `03b` trata o 422 "Nenhum registro foi localizado" da Jamef como NF sem dados, e não como erro), que já inclui a `02b`, junto com o `JAMEFAPI.tlpp` e o `JAMEFUPD.prw` (`C:\totvs\API-JAMEF`) e o `lograstro.app` de 03/12. A tela da logística não muda. Sem o `JAMEFAPI` compilado, a rota responde 501 e o LOGRASTRO não mostra o botão.
- **02/12/2026 (2ª):** compilar o `RESTLOGREL.tlpp` `2026-12-02b` (inclui a `02a`; na homologação no ambiente `romulo`) junto com o `LOGRASTRO.PRW` e o `lograstro.app` do repositório LOGRASTRO. A `02b` não muda nada na tela da logística.
- **02/12/2026:** compilar `RESTLOGREL.tlpp` `2026-12-02a` (na homologação, **no ambiente `romulo`**) e o `logrel.app` (o de 02/12 já inclui a aba Entregas de 25/11). Depois na produção. Colar o `planilha/Codigo.gs` novo no Apps Script. Conferir: gravar uma Observação iFood e vê-la no Histórico.
- **25/11/2026 (6ª):** compilar o `logrel.app` novo (aba Entregas) na homologação e depois na produção. A API não muda.
- **25/11/2026, produção:** ~~criar o `7=Outros` no `C5_ZINDICA`~~ (feito pelo usuário em 25/11); finalizar o 000650 e o 003050 como extravio; colar o `planilha/Codigo.gs` atual no Apps Script.
- **25/11/2026 (3ª):** compilar `RESTLOGREL.tlpp` `2026-11-25b` e o `logrel.app` (homologação e depois produção) e colar o `planilha/Codigo.gs` novo. Conferir se o `X3_CBOX` do `C5_TPFRETE` traz as 6 opções.
- **25/11/2026, envios parciais:**
  1. Homologação: compilar `LOGRELUPD.prw`.
  2. Rodar o `U_LOGRELUPD`, opção **Tabelas**, fora do expediente. Ele cria a **ZLE** e o **`ZLC_NF`**.
  3. Sair e entrar no Protheus.
  4. Compilar `RESTLOGREL.tlpp` `2026-11-25a`, que inclui a `24b`, e o `logrel.app`.
  5. Conferir num pedido faturado em 2 NFs: o bloco do 2º envio, gravar datas, "+ Cobrança deste envio" e o histórico.
  6. Depois, na produção, a mesma ordem. Colar o `planilha/Codigo.gs` novo, que tem a aba Envios.
- **24/11/2026 (5ª), finalização sem entrega:**
  1. Compilar `RESTLOGREL.tlpp` `2026-11-24b` e o `logrel.app` na homologação e depois na produção. A `24b` inclui o diagnóstico da `24a`.
  2. **Criar a opção `7=Outros` no combo (X3_CBOX) do `C5_ZINDICA`** pelo Configurador, nas duas bases. Sem ela, o "Outros" não aparece: a tela usa o combo do SX3.
  3. Na produção, finalizar o **000650** e o **003050** como extravio, com o reembolso de cada um. O 002731 está lançado como retorno "Outros" com reenvio no 003220; pode ficar assim ou passar para extravio (apagar o retorno e marcar finalizado).
  4. Colar o `planilha/Codigo.gs` novo no Apps Script.
- **24/11/2026, feito (informado pelo usuário):** a produção está compilada (API `2026-11-23b` e `logrel.app` de 24/11) e a planilha Google está ativa. As pendências de 22/11 e 23/11 sobre a compilação na produção e a planilha ficam resolvidas.
- **24/11/2026, projeto da logística reversa começou** (ver `IDEIAS-REVERSA-E-CTE.md`).
  - API `2026-11-24a`: rota só de leitura `GET /logistica/reversa/diagnostico` (`getVsLogRevDiag`, `DiagReversa`, `DiagLinhas`, `Faltam`). Nada mais mudou na API, e a tela não muda. **Compilada pelo usuário na homologação em 24/11** (base com cópia da produção até agosto de 2026) e lida de fora com o usuário de consulta. O resultado está no `IDEIAS-REVERSA-E-CTE.md`. Os números servem de ordem de grandeza.
  - Próximo passo, depois do diagnóstico: o **beta do cadastro da coleta**, que o usuário aprovou para melhorar depois.
- **23/11/2026:**
  1. Homologação: a API `2026-11-23b` e o `logrel.app` foram compilados pelo usuário e conferidos pela API em 23/11 (2.840 pedidos, endereço em 2.838, C5_MENNOTA em 2.770, `ZLH_OBS` C 250, 511 pedidos com informação faltando). O `logrel.app` da 2ª rodada (coluna Enviados hoje, cartões que filtram, filtro do Não saíram) também foi **compilado pelo usuário em 23/11**. Números esperados na tela, calculados pela API às 21:45 com as regras da tela:
     - cartões: informação faltando 510, saíram hoje 3 (000372, 000587, 000591, marcados "Saiu" no teste), em trânsito atrasados 1, faturados parados 96, sem previsão 3, sem dados para a NF-e 176;
     - colunas: Previstos 102, Faturados 96, Enviados 7, Enviados hoje 3, Entregues 2.635;
     - Programação: saem hoje 3, não saíram 167, com NF sem programação 3.

     A conferência visual fica com o usuário. Na homologação não há pedido retornado: a observação do retorno só pode ser testada depois que o usuário lançar um retorno.
  2. Conferir: gravar e alterar uma observação de retorno (aparece no Histórico); endereço e C5_MENNOTA na gaveta.
  3. Produção: criar o `ZLH_OBS` igual ao da homologação e depois compilar os mesmos fontes.
  5. Colar o `planilha/Codigo.gs` novo no Apps Script.
- **22/11/2026, ideia em estudo (nada implementado): logística reversa e CTEs de entrada.** Desenho, respostas do usuário e perguntas em aberto estão em `IDEIAS-REVERSA-E-CTE.md`. O usuário vai estudar como o faturamento lança as NFs e como cruzar isso no Protheus. **Não implementar antes dessas respostas.** Em 24/11 o usuário pediu para começar o projeto. As perguntas de 24/11 estão no documento.
- **22/11/2026:** criar a planilha Google, colar o `planilha/Codigo.gs`, cadastrar as propriedades (REST da produção 10407, usuário de leitura) e ligar a atualização automática. Conferir as contagens do Resumo com a tela.
- **19/11/2026 (4ª):** compilar `RESTLOGREL.tlpp` `2026-11-19c` (inclui a 19b, TES 610) e o `logrel.app` de 19/11 (telefone; inclui custos visíveis e Exportar XLSX).
- **19/11/2026 (3ª):** compilar o `RESTLOGREL.tlpp` `2026-11-19b` (TES 610) na homologação; conferir 000039 e 000432 na tela. Rodar a comparação da planilha com a produção (só leitura) quando houver permissão.
- **19/11/2026 (2ª):** compilar o `logrel.app` novo (custos visíveis + Exportar XLSX) e conferir o download do .xlsx dentro do Protheus.
- **19/11/2026, custos de frete e histórico:** **tabelas criadas e fontes compilados na homologação pelo usuário em 19/11.** **Carga conferida em 19/11 pela API da homologação (só leitura):** GET `2026-11-19a` em 3 s, `temCustos`/`temHistorico` verdadeiros, combos do SX3 certos; 2.838 pedidos no GET, 2.491 com cobrança, 2.571 cobranças (2.491 Envio + 80 Reentrega), R$ 1.118.408,44 na SC5 = R$ 1.118.408,44 na ZLC, nenhum pedido com CTE ou valor diferente entre SC5 e ZLC, nenhum item repetido, histórico origem 3 gravado com o usuário. 102 pedidos enviados sem CTE nenhum (4 de novembro) mostram o aviso "Falta lançar o CTE do envio". Ainda não havia nada lançado pela tela. Ainda conferir: CTE antigo virou cobrança de Envio; incluir/editar/excluir cobrança; histórico com o nome do usuário (não testado se `UsrRetName` funciona na thread do REST com o token da tela; no RESTPCPREL funciona); combo da situação no histórico. Na produção, depois dos campos `C5_Z*`, mesma ordem.
- **18/11/2026:** compilar o `RESTLOGREL.tlpp` `2026-11-18a` na produção (e na homologação) e conferir no Diagnóstico a versão e os campos que faltam.
- **16/11/2026:** compilar `RESTLOGREL.tlpp` `2026-11-16a` (séries), `LOGRELAPP.PRW` (só DANFE) e `logrel.app` (16/11 09:50). Conferir o DANFE de novo e as séries de um pedido com Z01 contra o RX Pedidos.
- **18/11/2026, compatibilizador dos campos `C5_Z*`: `COMPAT/LOGRELUPD.prw` (`U_LOGRELUPD`), não compilado nem testado.** Atende o pedido de 16/11.
  - **Exportar (homologação):**
    - pega todos os registros do SX3 com `X3_ARQUIVO = 'SC5'` e campo começando com `C5_Z`, com todas as colunas do registro;
    - pega também os gatilhos SX7 dos campos com `X3_TRIGGER = 'S'`;
    - cada coluna vai como `{"t": tipo, "v": valor}`, com texto em `Encode64`, para não estragar os campos codificados na troca de codificação;
    - grava `\logrelupd\LOGRELUPD_<emp>_<AAAAMMDD>.json` no servidor e copia para uma pasta local (`cGetFile` + `CpyS2T`);
    - avisa se faltar algum dos 17 campos que a API usa (`Esperados()`).
  - **Importar (produção):**
    - leva o arquivo local para o servidor (`CpyT2S`) e mostra a prévia: criar / já existe igual / já existe com outro tipo, tamanho ou decimal (nunca altera);
    - cria só o que falta, com `X3_ORDEM` = `Soma1` do maior da SC5;
    - se a pasta (`X3_FOLDER`) não existir no SXA, deixa o campo sem pasta; se a F3 não existir no SXB, só avisa;
    - cria os gatilhos que faltam;
    - fecha a SC5 e roda `X31UpdTable("SC5")`; depois confere as colunas por `TCStruct`.
  - **Não testado no TOTVS Cloud:**
    - o `RecLock` no SX3/SX7 (o `VSHISTUPD` usa o mesmo caminho e também não foi testado);
    - o `cGetFile`/`CpyS2T` no SmartClient do usuário.
  - **Se a cópia de arquivo falhar,** o JSON fica em `\logrelupd\` do servidor da homologação. Outra saída é o usuário mandar a lista da tela de exportação, para virar um compatibilizador com os campos fixos no fonte.
  - **Ordem na produção:**
    1. `LOGRELUPD` (fora do expediente);
    2. sair e entrar no Protheus;
    3. `RESTLOGREL` + `LOGRELAPP` + `logrel.app` de produção.
  - `C5_ZFRETE` já existe na produção (o RESTPEDIDOS usa). Deve aparecer como "já existe"; se aparecer com outra definição, conferir à mão.
  - **18/11, exportação feita na homologação** (ambiente `romulo`, arquivo `C:\Protheus\logrelupd_01_20261118.json` na estação, fora do Git):
    - **Conteúdo:** 38 campos `C5_Z*` e 1 gatilho. Os 17 da API vieram todos.
    - **Também vieram campos de outras rotinas:** `C5_ZUF`, `C5_ZNOMCLI`, `C5_ZBOLETO`, `C5_ZRECON` e outros. Por isso a importação passou a criar **só os campos de `Esperados()`** e os gatilhos deles. Os outros, se faltarem na produção, só aparecem na prévia. O único gatilho é o `C5_ZRECON` → `C5_ZRSERIE`, que não é da logística.
    - **Definições confirmadas na homologação:**
      - `C5_ZOBS` é **caracter 70**, não memo;
      - os valores (`C5_ZVLRCTE`, `C5_ZVCTERE`) são N 12,2;
      - as datas são D 8;
      - os campos da logística ficam na **pasta 3** do SXA, e a prévia mostra o nome dessa pasta na produção;
      - `C5_ZTPPEDI` (C 3, F3 `ZV` do SX5) é comercial e deve existir na produção.
    - `C5_ZPEDREN` estava com C 5 (o pedido tem 6 dígitos). O usuário corrigiu para **C 6** na homologação e exportou de novo às 08:46 de 18/11. Conferido: os 17 campos estão no arquivo. Falta importar na produção, fora do expediente.
- **15/11/2026:** compilar o `RESTLOGREL.tlpp` `2026-11-15b` e o `logrel.app` juntos (homologação, depois produção). Conferir que espécie e pesos gravados pela tela aparecem no pedido (MATA410) e saem na NF-e.
- Homologação funcionando desde 13/11/2026 (VSACESSO, RESTLOGREL, LOGRELAPP e logrel.app compilados). 1ª carga da planilha feita pelo usuário em 13/11/2026 (com pedidos recusados como "fora da consulta"). **A compilar juntos:** `RESTLOGREL.tlpp` `2026-11-13f` (inclui a `c`, a exclusão da remessa por conta e ordem (`d`), os retornos (`e`) e o `C5_FECENT` editável (`f`); o usuário cria `C5_ZDTRET`, `C5_ZMOTRET` e `C5_ZPEDREN`) (Previstos = todos sem NF, rota `/busca`, base com pedidos enviados) e o `logrel.app` regerado (reentrega, CTE da reentrega, indicador, busca dos pedidos fora da consulta). Com a API velha, a tela avisa que a busca falhou e esses pedidos ficam como "não encontrado". Conferir o desempenho do GET (o `NOT EXISTS` roda em toda a SC6 da filial).
- Conferir no Diagnóstico se aparece "Campos que faltam na SC5" e se o combo do C5_ZTPMAT chega com D=Pedestal.
- Confirmar com o usuário: base só `C5_TIPO = 'N'`; bloqueio dos dados comerciais depois da NF; regra de atraso com reentrega (conta a nova data); período pela emissão.
- O CSV não foi testado dentro do Protheus (download no navegador embutido), nem o "Escolher arquivo" da importação; colar do Excel não depende disso.
- Ideias não feitas: registrar envio em lote (vários pedidos, mesma data/CTE), atualização automática. (O log de quem alterou virou o histórico ZLH em 19/11/2026.)
