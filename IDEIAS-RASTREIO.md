# Ideia em estudo: rastreamento de pedidos (consulta para outros usuários)

**Situação (02/12/2026): só ideia, nada implementado.** Pedido do usuário: "preciso de tela onde outros usuários possam entrar e digitar o pedido, nome, CNPJ/CPF, nota fiscal... para saber o status desse pedido. Um rastreamento voltado a usuários. Essa tela ficaria fora do que já temos hoje, um outro menu de consulta."

## O que se entende do pedido

- Tela **só de consulta**, separada da tela da logística: **outro menu**, outro público (vendas, SAC, financeiro, gestão…).
- A pessoa digita **um dado que ela tem na mão** (pedido, nome do cliente, CNPJ/CPF, NF) e vê **em que pé está o pedido**, numa linguagem de rastreio (linha do tempo), sem a complexidade dos quadros.
- Não edita nada e não mostra o que é interno da logística (custos, CTE × cobrado, reembolso, observações internas).

## Proposta de desenho

### Peças

| Peça | Proposta |
|---|---|
| Menu | Fonte novo `LOGRASTRO/LOGRASTRO.PRW` (`U_LOGRASTRO` → `FwCallApp("lograstro")`), separado do `U_LOGRELAPP`. Quem tem o menu consulta; quem tem só ele não abre a tela da logística. |
| Tela | **Mesmo projeto Angular** (`app/`), 2ª entrada e 2º build gerando `lograstro.app`. Motivo: a etapa, o prazo, os envios parciais e o "junto com o 1º envio" vêm do `montar()`/`envios()` do `painel.ts`; reaproveitando, o status do rastreio é **sempre igual** ao dos Quadros (a planilha Google já é uma 2ª cópia dessas regras; uma 3ª seria pior). |
| API | Rota nova no `RESTLOGREL.tlpp`: `GET /logistica/rastreio?q=<texto>` (formato que já funciona no TOTVS Cloud). Duas fases: (1) transforma o texto em uma lista de pedidos; (2) monta esses pedidos com o mesmo caminho da `/busca` (sem filtro de período) e **tira os campos internos** antes de responder. |

### Busca (um campo só, com detecção)

| O que foi digitado | Onde procura |
|---|---|
| até 6 dígitos | pedido (`C5_NUM`, completa com zeros) **e** NF (`C6_NOTA`/`F2_DOC`, completa com zeros); mostra as duas origens se as duas acharem |
| 7 a 9 dígitos | NF |
| 11 dígitos (com ou sem máscara) | CPF (`A1_CGC`) |
| 14 dígitos (com ou sem máscara) | CNPJ (`A1_CGC`) |
| 8 dígitos com "/" ou opção "raiz" | todas as filiais do CNPJ (a decidir) |
| texto (3+ letras) | nome / nome fantasia (`A1_NOME`/`A1_NREDUZ`, sem acento, `LIKE`) → primeiro a lista de clientes, depois os pedidos do escolhido |
| (a decidir) nº de série | `Z01_SERIE` → pedido (útil para o SAC, o cliente liga com a série do terminal) |

- Cliente de devolução/beneficiamento (D/B) procura na SA2, como a API já faz.
- Limite de resultados (ex.: 50 pedidos, mais novos primeiro) com aviso "refine a busca".
- Pedido e NF buscam **sem filtro** (como a `/busca`); CNPJ e nome, a decidir se trazem tudo ou só os últimos N meses.

### Resultado

1. **Lista** (quando a busca acha vários): pedido, emissão, cliente, cidade/UF, NF, selo da situação.
2. **Rastreio do pedido** (clique na lista, ou direto quando acha um só):
   - cabeçalho: pedido, cliente, CNPJ/CPF, entrega em cidade/UF, situação atual em destaque;
   - **linha do tempo**: Pedido recebido (emissão) → Faturado (NF e data) → Saída programada (`C5_FECENT`) → Enviado (data, transportadora, CTE) → Previsão de entrega (`C5_ZDTPREV`, "no prazo" / "atrasado") → Entregue;
   - exceções em linguagem simples: reentrega ("nova tentativa de entrega em …"), retorno ("a mercadoria voltou; reenviada no pedido X"), finalizado sem entrega ("encerrado: fale com a logística");
   - **envios parciais**: uma linha do tempo por NF ("Envio 1 de 2");
   - itens: produto, quantidade e, se houver, números de série (Z01).
3. Botão **Imprimir DANFE** reaproveitando o `JsToAdvpl` do `LOGRELAPP.PRW` (o PRW novo teria a mesma função). A decidir.

### Fica de fora (proposta)

Custos de frete (ZLC), frete cobrado, valor do CTE, reembolso, histórico (ZLH), observações internas (retorno, iFood, descrição do indicador), telefone do cliente, peso/volume. Indicador de atraso: mostrar só "atrasado", sem o motivo (a decidir).

### Fases

1. Busca + linha do tempo com o que a SC5/SF2/ZLE já têm (nada para criar no dicionário).
2. **"Em produção"** antes do faturamento, cruzando com as OPs (o RX Pedidos já liga pedido × OP).
3. **Link de rastreio da transportadora** (URL por transportadora do SA4 + CTE/NF) e, mais tarde, as APIs das transportadoras (próximo passo citado no comunicado de 19/11).
4. Variante **externa** para o próprio cliente (fora do Protheus, exigindo dois dados juntos, ex.: CNPJ + NF, para ninguém listar pedido alheio). Só se o usuário quiser.

## Perguntas ao usuário (em aberto)

1. **Quem vai usar?** Só usuários internos do Protheus (vendas, SAC…) ou também o **cliente final**? Se for o cliente, a tela não pode ficar dentro do Protheus.
2. **Trava de acesso na rota nova:** só o menu (como o LOGREL hoje) ou alguma trava na API? (regra: não pôr `U_VSAPIACE` sem perguntar).
3. **O que mostrar:** transportadora e nº do CTE sim? Motivo do atraso? Itens e números de série? Botão de DANFE?
4. **Busca por série** (Z01) e por **raiz do CNPJ** (todas as filiais) entram?
5. **Período** da busca por nome/CNPJ: tudo, ou só os últimos 12/24 meses?
6. **Remessa por conta e ordem** (TES 612, fora da tela da logística): no rastreio, esconder também ou mostrar?
7. Em que **módulo/menu** fica (SIGAFAT, SIGACRM…)? Nome da rotina (`U_LOGRASTRO` está bom?).
