#include "totvs.ch"

// ============================================================================
// JAMEFENT - verificacao das entregas da Jamef (06/12/2026, pedido do usuario:
// "um job para verificar automaticamente se o pedido foi entregue na api da
// jamef ... um card novo onde aparece os pedidos entregues e so sair do card
// quando tiver uma acao da logistica"; "pode fazer, usando a ZLH").
//
// NAO grava a data de entrega. Para cada envio da Jamef que ja saiu e ainda
// esta sem entrega, consulta o rastreio (U_JAMEFRAS, fonte JAMEFAPI.tlpp do
// projeto Rastreamento-JAMEF) e, quando acha o evento de entrega, grava UMA
// linha no historico da logistica (ZLH), sem tabela nova:
//   ZLH_CAMPO = "JMENT", ZLH_ACAO = "I", ZLH_ORIGEM = "4" (Jamef automatico),
//   ZLH_USUARI = "JAMEF (automatico)", ZLH_VALNOV = texto para o historico,
//   ZLH_OBS = "D|NF|SERIE|AAAAMMDD|HH:MM|EVENTO"   (D = entrega detectada)
// A tela da logistica (LOGREL) mostra essas NFs no card "Entregues na Jamef".
// So a logistica tira a NF do card (rota POST /logistica/jamef/entrega do
// RESTLOGREL): confirmar grava a data pelo caminho normal (com historico) e a
// linha "C|NF|SERIE|AAAAMMDD"; descartar grava "X|NF|SERIE|motivo". Lancar a
// data de entrega pela gaveta tambem resolve. Vale a linha JMENT mais recente
// de cada pedido+NF+serie.
//
// Quem e consultado (filial aberta):
//   - 1o envio do pedido (SC5): C5_ZDTENV nos ultimos JE_DIAS dias, sem a
//     entrega final (C5_ZNDENT com C5_ZREENTR = Sim, senao C5_ZDTENTR), sem
//     retorno (C5_ZDTRET) e nao finalizado sem entrega (ultima FINALIZ da
//     ZLH). A NF e a mais antiga do pedido (o "nfPrincipal" do RESTLOGREL).
//     Transportadora Jamef no pedido (C5_TRANSP) ou na NF (F2_TRANSP);
//   - envios seguintes (ZLE): ZLE_DTENV nos ultimos JE_DIAS dias, sem
//     ZLE_DTENTR e com ZLE_TRANSP da Jamef;
//   - fora: NF cuja ultima linha JMENT e "D" (ja esta no card) ou "X"
//     (descartada pela logistica: nao volta para o card).
// Jamef = SA4 com a raiz do CNPJ JE_RAIZ ou "JAMEF" no nome (regra do RESTLOGREL).
// Entrega (regra unica com a janela do LOGREL e o LOGRASTRO, 06/12/2026 2a) =
// o ULTIMO evento "ENTREGA REALIZADA" ou "INFORMADO REALIZACAO ENTREGA" (no
// redespacho o agente informa o dia da entrega, as vezes duas vezes, e o
// comprovante "DOCUMENTO ASSINADO (AGENTE)" chega dias depois); sem eles, o 1o
// com codigoOcorrencia "01" ou "DOCUMENTO ASSINADO" (vistos na producao da Jamef
// em 03/12/2026, os dois com o codigo 01).
//
// Limite da Jamef: 1 consulta de rastreio a cada 2 s por IP (o mesmo IP das
// telas LOGREL e LOGRASTRO). Espera JE_PAUSA ms antes de cada consulta; num
// 429 espera 5 s e tenta de novo uma vez; no 2o 429 ou em 3 falhas seguidas,
// para (o resto fica para a proxima vez).
//
// Como roda:
//   - PRODUCAO: Schedule (SIGACFG), rotina JAMEFENT por empresa/filial, sem
//     perguntas. Sugestao: 3 vezes ao dia (08:00, 12:00, 17:00). Ate
//     JE_MAXJOB consultas por execucao, sem o intervalo da tela.
//   - HOMOLOGACAO (o Schedule nao roda la) e a qualquer hora: botao "Verificar
//     agora" do LOGREL, rota POST /logistica/jamef/verificar do RESTLOGREL, em
//     lotes (U_JAMEFENL com cursor). Pela tela, so JE_INTERV minutos depois da
//     ultima verificacao concluida.
//   - Menu: U_JAMEFENT roda na filial aberta e mostra o resumo.
// Cada verificacao concluida grava uma linha ZLH_CAMPO = "JMEXEC" (pedido em
// branco) com o resumo; a tela mostra a ultima (U_JAMEFENI).
// So uma execucao por filial ao mesmo tempo (LockByName).
// Fonte em ASCII puro; nomes com ate 10 caracteres (AdvPL).
// ============================================================================

// Versao do job: vai no GET da logistica (jamefVerif.versaoJob) e na resposta do
// "Verificar agora", para conferir qual fonte o REST esta rodando. Subir a cada mudanca.
// 2026-12-06b: 1a versao. 2026-12-06c: sem Break (500 no intervalo) e entrega do agente.
#define JE_VERSAO "2026-12-06c"
#define JE_DIAS   60
#define JE_PAUSA  2100
#define JE_RAIZ   "20147617"
#define JE_INTERV 120
#define JE_MAXJOB 300
#define JE_LOTE   15
#define JE_ORIGEM "4"
#define JE_USUAR  "JAMEF (automatico)"
#define JE_OWNER  "OWNER = SYS_CONTEXT('USERENV','CURRENT_SCHEMA')"

/*/{Protheus.doc} JAMEFENT
Verifica as entregas da Jamef (ver o cabecalho do fonte). No Schedule: rotina
JAMEFENT por empresa/filial. Pelo menu: filial aberta, com resumo.
@type function
@author Romulo Garcia
@since 06/12/2026
@param aParam, array, {empresa, filial} (Schedule)
/*/
User Function JAMEFENT(aParam)
   Local lEnv := .F.
   Local cLog := ""
   Local cEmp := "01"
   Local cFil := "0101"

   If Type("cEmpAnt") != "C" .or. Empty(cEmpAnt)
      If ValType(aParam) == "A" .and. Len(aParam) >= 2 .and. ValType(aParam[1]) == "C" .and. ValType(aParam[2]) == "C"
         cEmp := aParam[1]
         cFil := aParam[2]
      EndIf
      RpcSetType(3)
      RpcSetEnv(cEmp, cFil)
      lEnv := .T.
   EndIf
   If IsBlind()
      cLog := Rodar("S")
      ConOut("[JAMEFENT " + cEmpAnt + "/" + cFilAnt + "] " + StrTran(cLog, CRLF, " | "))
   Else
      FWMsgRun(, {|| cLog := Rodar("M") }, "JAMEFENT", "Consultando a Jamef (1 nota a cada 2 segundos)...")
      Aviso("JAMEFENT - entregas da Jamef", cLog, {"Ok"}, 3)
   EndIf
   If lEnv
      RpcClearEnv()
   EndIf
Return

// Rotina sem perguntas no Schedule
Static Function SchedDef()
Return {"P", "PARAMDEF", "", {}, ""}

// Schedule (S) e menu (M): uma passada so, sem o intervalo da tela
Static Function Rodar(cOrig)
   Local jPar := JsonObject():New()
   Local jR   := Nil
   jPar["max"]       := JE_MAXJOB
   jPar["origem"]    := cOrig
   jPar["intervalo"] := .F.
   jR := U_JAMEFENL(jPar)
Return Resumo(jR)

Static Function Resumo(jR)
   Local cLog := ""
   If !jR["ok"]
      Return "Nao rodou: " + jR["mensagem"]
   EndIf
   cLog := "Entregas da Jamef - " + Dmy(Date()) + " " + Left(Time(), 5) + " (filial " + cFilAnt + ")" + CRLF + ;
      "Envios da Jamef sem entrega (envio nos ultimos " + cValToChar(JE_DIAS) + " dias): " + cValToChar(jR["candidatos"]) + CRLF + ;
      "Consultas na Jamef: " + cValToChar(jR["consultas"]) + CRLF + ;
      "Entregas encontradas (aguardando a logistica no LOGREL): " + cValToChar(jR["entregas"]) + CRLF + ;
      "Ainda em transporte: " + cValToChar(jR["emTransito"]) + CRLF + ;
      "Sem dados na Jamef (nota ainda nao registrada): " + cValToChar(jR["semDados"])
   If !Empty(jR["parou"])
      cLog += CRLF + jR["parou"]
   ElseIf !jR["fim"]
      cLog += CRLF + "Parou no limite de " + cValToChar(JE_MAXJOB) + " consultas: o resto fica para a proxima execucao."
   EndIf
   If Len(jR["erros"]) > 0
      cLog += CRLF + CRLF + "Erros:" + CRLF + ArrTxt(jR["erros"], CRLF)
   EndIf
Return cLog

/*/{Protheus.doc} JAMEFENL
Um lote da verificacao das entregas da Jamef na filial aberta. Usada pelo
Schedule/menu (uma passada) e pela rota POST /logistica/jamef/verificar do
RESTLOGREL (lotes com cursor).
@type function
@author Romulo Garcia
@since 06/12/2026
@param jPar, json, {"cursor": "" (1o lote) ou o "cursor" do lote anterior,
   "max": consultas neste lote, "origem": "T" tela, "S" Schedule, "M" menu,
   "intervalo": .T. respeita JE_INTERV no 1o lote, "totais": {"consultas",
   "entregas"} dos lotes anteriores (para o resumo da verificacao)}
@return json, {"ok", "codigo", "mensagem", "candidatos", "consultas",
   "entregas", "emTransito", "semDados", "erros", "detectadas", "cursor"
   ("" no fim), "fim", "parou", "liberaEm"}
/*/
User Function JAMEFENL(jPar)
   Local jRet  := JsonObject():New()
   Local cTrav := ""
   If ValType(jPar) != "J"
      jPar := JsonObject():New()
   EndIf
   jRet["ok"]         := .F.
   jRet["codigo"]     := ""
   jRet["mensagem"]   := ""
   jRet["candidatos"] := 0
   jRet["consultas"]  := 0
   jRet["entregas"]   := 0
   jRet["emTransito"] := 0
   jRet["semDados"]   := 0
   jRet["erros"]      := {}
   jRet["detectadas"] := {}
   jRet["cursor"]     := ""
   jRet["fim"]        := .F.
   jRet["parou"]      := ""
   jRet["liberaEm"]   := ""
   jRet["versaoJob"]  := JE_VERSAO
   cTrav := "JAMEFENT" + cEmpAnt + cFilAnt
   If !LockByName(cTrav, .T., .F.)
      jRet["codigo"]   := "EM_USO"
      jRet["mensagem"] := "Outra verificacao das entregas da Jamef esta rodando nesta filial."
      Return jRet
   EndIf
   Lote(jPar, jRet)
   UnLockByName(cTrav, .T., .F.)
Return jRet

/*/{Protheus.doc} JAMEFENI
Situacao da verificacao para a tela (GET /logistica/pedidos do RESTLOGREL):
{"ativo", "intervalo", "dias", "ultimaEm" (AAAA-MM-DD HH:MM), "ultimaPor",
"ultimaResumo", "ultimaOrigem", "liberaEm"}. Textos em CP1252 (o RESTLOGREL
converte). Nunca da erro: falha = ativo .F.
@type function
@author Romulo Garcia
@since 06/12/2026
@return json
/*/
User Function JAMEFENI()
   Local jRet   := JsonObject():New()
   Local aU     := {}
   Local aErr   := {}
   Local bErrAn := ErrorBlock({|oE| Break(oE) })
   jRet["ativo"]        := .F.
   jRet["intervalo"]    := JE_INTERV
   jRet["dias"]         := JE_DIAS
   jRet["ultimaEm"]     := ""
   jRet["ultimaPor"]    := ""
   jRet["ultimaResumo"] := ""
   jRet["ultimaOrigem"] := ""
   jRet["liberaEm"]     := ""
   jRet["versaoJob"]    := JE_VERSAO
   Begin Sequence
      jRet["ativo"] := FindFunction("U_JAMEFRAS") .and. TemZlh()
      If jRet["ativo"]
         aU := Ultima(aErr)
         If !Empty(aU[1])
            jRet["ultimaEm"]     := Iso(aU[1]) + " " + Left(aU[2], 5)
            jRet["ultimaPor"]    := AllTrim(aU[3])
            jRet["ultimaResumo"] := AllTrim(aU[4])
            jRet["ultimaOrigem"] := AllTrim(aU[5])
            If Minutos(aU[1], aU[2]) < JE_INTERV
               jRet["liberaEm"] := Libera(aU[1], aU[2])
            EndIf
         EndIf
      EndIf
   Recover
      jRet["ativo"] := .F.
   End Sequence
   ErrorBlock(bErrAn)
Return jRet

Static Function Lote(jPar, jRet)
   Local cCursor := ""
   Local nMax    := JE_LOTE
   Local cOrig   := "T"
   Local lInterv := .F.
   Local aErr    := {}
   Local aDet    := {}
   Local aJam    := {}
   Local aCand   := {}
   Local aFila   := {}
   Local aUlt    := {}
   Local aEnt    := {}
   Local jEst    := Nil
   Local jF      := Nil
   Local jR      := Nil
   Local jC      := Nil
   Local jD      := Nil
   Local cErroJ  := ""
   Local cCnpj   := ""
   Local cUltKey := ""
   Local cParou  := ""
   Local cErr    := ""
   Local nI      := 0
   Local nCons   := 0
   Local nEnt    := 0
   Local nTrans  := 0
   Local nSemDad := 0
   Local nFalhas := 0
   Local nStatus := 0
   Local nTent   := 0
   Local nErrIni := 0
   Local lFim    := .F.
   Local lOk     := .F.
   Local bErrOld := ErrorBlock({|oE| Break(oE) })
   Local oErr    := Nil

   If ValType(jPar["cursor"]) == "C"
      cCursor := jPar["cursor"]
   EndIf
   If ValType(jPar["max"]) == "N" .and. jPar["max"] > 0
      nMax := jPar["max"]
   EndIf
   If ValType(jPar["origem"]) == "C" .and. !Empty(jPar["origem"])
      cOrig := Upper(Left(jPar["origem"], 1))
   EndIf
   lInterv := ValType(jPar["intervalo"]) == "L" .and. jPar["intervalo"]

   // Recusas saem por Exit de um Do While de uma volta: no REST do TOTVS Cloud um
   // Break sem objeto nao chega ao Recover e derruba a thread (achado 06/12/2026:
   // "Verificar agora" dentro do intervalo dava 500 sem mensagem)
   Begin Sequence
   Do While .T.
      If !FindFunction("U_JAMEFRAS")
         jRet["codigo"]   := "SEM_JAMEF"
         jRet["mensagem"] := "A integracao com a Jamef (JAMEFAPI.tlpp) nao esta compilada neste ambiente."
         Exit
      EndIf
      If !TemZlh()
         jRet["codigo"]   := "SEM_ZLH"
         jRet["mensagem"] := "O historico da logistica (ZLH com o ZLH_OBS) nao existe neste ambiente."
         Exit
      EndIf
      DbSelectArea("SC5")
      If SC5->(FieldPos("C5_ZDTENV")) == 0 .or. SC5->(FieldPos("C5_ZDTENTR")) == 0
         jRet["codigo"]   := "SEM_CAMPOS"
         jRet["mensagem"] := "Campos C5_ZDTENV/C5_ZDTENTR nao existem: rode o U_LOGRELUPD."
         Exit
      EndIf
      If Empty(cCursor) .and. lInterv
         aUlt := Ultima(aErr)
         If !Empty(aUlt[1]) .and. Minutos(aUlt[1], aUlt[2]) < JE_INTERV
            jRet["codigo"]   := "INTERVALO"
            jRet["liberaEm"] := Libera(aUlt[1], aUlt[2])
            jRet["mensagem"] := "A ultima verificacao terminou em " + Dmy(aUlt[1]) + " " + Left(aUlt[2], 5) + ;
               ". A proxima fica liberada as " + Right(jRet["liberaEm"], 5) + "."
            Exit
         EndIf
      EndIf
      aJam := TranspJam(aErr)
      If Len(aJam) == 0
         jRet["codigo"]   := "SEM_TRANSP"
         jRet["mensagem"] := "Nenhuma transportadora Jamef na SA4 (raiz " + JE_RAIZ + " ou JAMEF no nome)."
         Exit
      EndIf
      // sem o estado das NFs, a mesma entrega seria gravada de novo: para
      nErrIni := Len(aErr)
      jEst := Estados(aErr)
      If Len(aErr) > nErrIni
         jRet["codigo"]   := "ERRO"
         jRet["mensagem"] := "Nao foi possivel ler o historico da Jamef na ZLH: " + aErr[Len(aErr)]
         Exit
      EndIf
      aCand := Candidatos(aJam, jEst, aErr)
      For nI := 1 to Len(aCand)
         If aCand[nI]["chave"] > cCursor
            aAdd(aFila, aCand[nI])
         EndIf
      Next nI
      jRet["candidatos"] := Len(aFila)
      cCnpj   := Digitos(AllTrim(SM0->M0_CGC))
      cUltKey := cCursor
      lFim    := .T.

      For nI := 1 to Len(aFila)
         If nCons >= nMax
            lFim := .F.
            Exit
         EndIf
         jC := aFila[nI]
         jF := JsonObject():New()
         jF["documentoRemetente"] := cCnpj
         jF["numeroNotaFiscal"]   := SemZeros(jC["nf"])
         jF["serieNotaFiscal"]    := jC["serie"]
         nTent := 0
         Do While .T.
            // a 1a consulta da verificacao nao espera; as outras (e a 1a de um lote seguinte) sim
            If nCons > 0 .or. nTent > 0 .or. !Empty(cCursor)
               Sleep(IIf(nTent > 0, 5000, JE_PAUSA))
            EndIf
            cErroJ := ""
            jR := U_JAMEFRAS(jF, @cErroJ)
            nCons++
            nStatus := 0
            If ValType(jR) == "J" .and. ValType(jR["status"]) == "N"
               nStatus := jR["status"]
            EndIf
            If nStatus == 429 .and. nTent == 0
               nTent++
               Loop
            EndIf
            Exit
         EndDo
         If ValType(jR) != "J"
            nFalhas++
            aAdd(aErr, Rotulo(jC) + ": " + Ascii(cErroJ))
            cUltKey := jC["chave"]
            // sem token, sem configuracao ou Jamef fora: nao adianta insistir
            If nFalhas >= 3
               cParou := "Parou depois de 3 falhas seguidas na Jamef."
               lFim := .F.
               Exit
            EndIf
            Loop
         EndIf
         nFalhas := 0
         If nStatus == 429
            // esta NF nao foi consultada: o cursor fica antes dela
            cParou := "A Jamef limitou as consultas (429). O resto fica para depois."
            lFim := .F.
            Exit
         EndIf
         cUltKey := jC["chave"]
         If nStatus == 404 .or. nStatus == 422
            nSemDad++
            Loop
         EndIf
         If nStatus < 200 .or. nStatus > 299
            aAdd(aErr, Rotulo(jC) + ": Jamef HTTP " + cValToChar(nStatus) + " " + Ascii(SStr(jR["mensagem"])))
            Loop
         EndIf
         aEnt := Entrega(jR["dado"])
         If Empty(aEnt[1])
            nTrans++
            Loop
         EndIf
         cErr := Detecta(jC, aEnt)
         If !Empty(cErr)
            aAdd(aErr, Rotulo(jC) + ": " + cErr)
            Loop
         EndIf
         nEnt++
         jD := JsonObject():New()
         jD["pedido"] := jC["pedido"]
         jD["nf"]     := jC["nf"]
         jD["serie"]  := jC["serie"]
         jD["data"]   := Iso(aEnt[1])
         jD["hora"]   := aEnt[2]
         aAdd(aDet, jD)
      Next nI

      If lFim
         cErr := Concluir(jPar, cOrig, nCons, nEnt)
         If !Empty(cErr)
            aAdd(aErr, cErr)
         EndIf
      EndIf
      lOk := .T.
      Exit
   EndDo
   Recover Using oErr
      jRet["codigo"]   := "ERRO"
      jRet["mensagem"] := "Erro na verificacao: " + TxtErro(oErr)
   End Sequence
   ErrorBlock(bErrOld)

   jRet["ok"]         := lOk
   jRet["consultas"]  := nCons
   jRet["entregas"]   := nEnt
   jRet["emTransito"] := nTrans
   jRet["semDados"]   := nSemDad
   jRet["erros"]      := aErr
   jRet["detectadas"] := aDet
   jRet["fim"]        := lOk .and. lFim
   jRet["cursor"]     := IIf(lOk .and. !lFim, cUltKey, "")
   jRet["parou"]      := cParou
Return Nil

// Envios candidatos, ordenados pela chave (envio + pedido + NF + serie). Cada
// um: {tipo P|E, pedido, nf, serie, dtenv (AAAAMMDD), chave}. P = 1o envio
// (SC5), E = envio seguinte (ZLE).
Static Function Candidatos(aJam, jEst, aErr)
   Local aRet   := {}
   Local aR     := {}
   Local cDesde := DToS(Date() - JE_DIAS)
   Local cQ     := ""
   Local aBind  := {}
   Local lRet   := SC5->(FieldPos("C5_ZDTRET")) > 0
   Local lRee   := SC5->(FieldPos("C5_ZREENTR")) > 0 .and. SC5->(FieldPos("C5_ZNDENT")) > 0
   Local lZle   := AliasInDic("ZLE")
   Local cPed   := ""
   Local cAnt   := ""
   Local cNf    := ""
   Local cSer   := ""
   Local cEst   := ""
   Local nI     := 0

   // ---- 1o envio: SC5 + NFs do pedido (a 1a linha de cada pedido e a NF mais antiga) ----
   cQ := "SELECT DISTINCT SC5.C5_NUM, SC5.C5_TRANSP, SC5.C5_ZDTENV, SC5.C5_ZDTENTR" + ;
      IIf(lRee, ", SC5.C5_ZREENTR, SC5.C5_ZNDENT", "") + ;
      ", SF2.F2_EMISSAO, SF2.F2_DOC, SF2.F2_SERIE, SF2.F2_TRANSP " + ;
      "FROM " + RetSqlName("SC5") + " SC5 " + ;
      "JOIN " + RetSqlName("SC6") + " IT ON IT.C6_FILIAL = SC5.C5_FILIAL AND IT.C6_NUM = SC5.C5_NUM " + ;
      "AND IT.C6_NOTA <> ' ' AND IT.D_E_L_E_T_ = ' ' " + ;
      "JOIN " + RetSqlName("SF2") + " SF2 ON SF2.F2_FILIAL = ? AND SF2.F2_DOC = IT.C6_NOTA " + ;
      "AND SF2.F2_SERIE = IT.C6_SERIE AND SF2.D_E_L_E_T_ = ' ' " + ;
      "WHERE SC5.C5_FILIAL = ? AND SC5.D_E_L_E_T_ = ' ' AND SC5.C5_ZDTENV >= ? " + ;
      IIf(lRet, "AND SC5.C5_ZDTRET = ' ' ", "") + ;
      "AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("ZLH") + " H WHERE H.ZLH_FILIAL = ? AND H.ZLH_PEDIDO = SC5.C5_NUM " + ;
      "AND H.ZLH_CAMPO = 'FINALIZ' AND H.D_E_L_E_T_ = ' ' AND RTRIM(H.ZLH_VALNOV) = 'Sim' " + ;
      "AND H.R_E_C_N_O_ = (SELECT MAX(H2.R_E_C_N_O_) FROM " + RetSqlName("ZLH") + " H2 WHERE H2.ZLH_FILIAL = H.ZLH_FILIAL " + ;
      "AND H2.ZLH_PEDIDO = H.ZLH_PEDIDO AND H2.ZLH_CAMPO = 'FINALIZ' AND H2.D_E_L_E_T_ = ' ')) " + ;
      "ORDER BY SC5.C5_NUM, SF2.F2_EMISSAO, SF2.F2_DOC"
   aBind := {FWxFilial("SF2"), FWxFilial("SC5"), cDesde, FWxFilial("ZLH")}
   aR := Linhas("pedidos", cQ, aBind, aErr)
   For nI := 1 to Len(aR)
      cPed := AllTrim(SStr(aR[nI]["C5_NUM"]))
      // so a 1a NF de cada pedido (a mais antiga)
      If cPed == cAnt
         Loop
      EndIf
      cAnt := cPed
      If lRee .and. SimNao(aR[nI]["C5_ZREENTR"]) == "SIM"
         If !Empty(DtTxt(aR[nI]["C5_ZNDENT"]))
            Loop
         EndIf
      ElseIf !Empty(DtTxt(aR[nI]["C5_ZDTENTR"]))
         Loop
      EndIf
      If aScan(aJam, AllTrim(SStr(aR[nI]["C5_TRANSP"]))) == 0 .and. aScan(aJam, AllTrim(SStr(aR[nI]["F2_TRANSP"]))) == 0
         Loop
      EndIf
      cNf  := AllTrim(SStr(aR[nI]["F2_DOC"]))
      cSer := AllTrim(SStr(aR[nI]["F2_SERIE"]))
      cEst := jEst[cPed + "|" + cNf + "|" + cSer]
      If ValType(cEst) == "C" .and. (cEst == "D" .or. cEst == "X")
         Loop
      EndIf
      aAdd(aRet, Cand("P", cPed, cNf, cSer, DtTxt(aR[nI]["C5_ZDTENV"])))
   Next nI

   // ---- envios seguintes: ZLE ----
   If lZle
      aR := Linhas("envios", "SELECT ZLE_PEDIDO, ZLE_NF, ZLE_SERIE, ZLE_DTENV, ZLE_TRANSP FROM " + RetSqlName("ZLE") + ;
         " WHERE ZLE_FILIAL = ? AND D_E_L_E_T_ = ' ' AND ZLE_DTENV >= ? AND ZLE_DTENTR = ' ' ORDER BY ZLE_DTENV, ZLE_PEDIDO, ZLE_NF", ;
         {FWxFilial("ZLE"), cDesde}, aErr)
      For nI := 1 to Len(aR)
         If aScan(aJam, AllTrim(SStr(aR[nI]["ZLE_TRANSP"]))) == 0
            Loop
         EndIf
         cPed := AllTrim(SStr(aR[nI]["ZLE_PEDIDO"]))
         cNf  := AllTrim(SStr(aR[nI]["ZLE_NF"]))
         cSer := AllTrim(SStr(aR[nI]["ZLE_SERIE"]))
         cEst := jEst[cPed + "|" + cNf + "|" + cSer]
         If ValType(cEst) == "C" .and. (cEst == "D" .or. cEst == "X")
            Loop
         EndIf
         aAdd(aRet, Cand("E", cPed, cNf, cSer, DtTxt(aR[nI]["ZLE_DTENV"])))
      Next nI
   EndIf
   aSort(aRet, , , {|a, b| a["chave"] < b["chave"]})
Return aRet

Static Function Cand(cTipo, cPed, cNf, cSer, cDtEnv)
   Local jC := JsonObject():New()
   jC["tipo"]   := cTipo
   jC["pedido"] := cPed
   jC["nf"]     := cNf
   jC["serie"]  := cSer
   jC["dtenv"]  := cDtEnv
   jC["chave"]  := PadR(cDtEnv, 8) + PadR(cPed, 10) + PadR(cNf, 12) + PadR(cSer, 5)
Return jC

// Estado da ultima linha JMENT de cada pedido+NF+serie: jEst["pedido|nf|serie"] = D, C ou X
Static Function Estados(aErr)
   Local jEst := JsonObject():New()
   Local aR   := {}
   Local aP   := {}
   Local nI   := 0
   aR := Linhas("historico da Jamef", "SELECT ZLH_PEDIDO, " + ObsCol(aErr) + " AS OBS FROM " + RetSqlName("ZLH") + ;
      " WHERE ZLH_FILIAL = ? AND ZLH_CAMPO = 'JMENT' AND D_E_L_E_T_ = ' ' ORDER BY ZLH_DATA, ZLH_HORA, R_E_C_N_O_", ;
      {FWxFilial("ZLH")}, aErr)
   For nI := 1 to Len(aR)
      aP := Partes(AllTrim(cValToChar(aR[nI]["OBS"])))
      If Len(aP) >= 3
         jEst[AllTrim(SStr(aR[nI]["ZLH_PEDIDO"])) + "|" + AllTrim(aP[2]) + "|" + AllTrim(aP[3])] := AllTrim(aP[1])
      EndIf
   Next nI
Return jEst

// {data, hora HH:MM, texto do evento} da entrega; {CToD(""), "", ""} se nao entregue
Static Function Entrega(aDado)
   Local aReal := {CToD(""), "", ""}
   Local aOutr := {CToD(""), "", ""}
   Local aRast := {}
   Local aEv   := {}
   Local aDH   := {}
   Local jE    := Nil
   Local cSt   := ""
   Local cCod  := ""
   Local lReal := .F.
   Local nI    := 0
   Local nJ    := 0
   Local nK    := 0
   If ValType(aDado) != "A"
      Return aReal
   EndIf
   For nI := 1 to Len(aDado)
      If ValType(aDado[nI]) != "J" .or. ValType(aDado[nI]["rastreamento"]) != "A"
         Loop
      EndIf
      aRast := aDado[nI]["rastreamento"]
      For nJ := 1 to Len(aRast)
         If ValType(aRast[nJ]) != "J" .or. ValType(aRast[nJ]["eventosRastreio"]) != "A"
            Loop
         EndIf
         aEv := aRast[nJ]["eventosRastreio"]
         For nK := 1 to Len(aEv)
            jE := aEv[nK]
            If ValType(jE) != "J"
               Loop
            EndIf
            cSt := AllTrim(Upper(Ascii(SStr(jE["status"]))))
            If ValType(jE["codigoOcorrencia"]) == "N"
               cCod := StrZero(jE["codigoOcorrencia"], 2)
            Else
               cCod := AllTrim(SStr(jE["codigoOcorrencia"]))
            EndIf
            lReal := "ENTREGA REALIZADA" $ cSt .or. "REALIZACAO ENTREGA" $ cSt
            If !lReal .and. !(cCod == "01" .or. "DOCUMENTO ASSINADO" $ cSt)
               Loop
            EndIf
            aDH := DataJm(SStr(jE["data"]))
            If Empty(aDH[1])
               Loop
            EndIf
            If lReal
               If Empty(aReal[1]) .or. DToS(aDH[1]) + aDH[2] > DToS(aReal[1]) + aReal[2]
                  aReal := {aDH[1], aDH[2], cSt}
               EndIf
            ElseIf Empty(aOutr[1]) .or. DToS(aDH[1]) + aDH[2] < DToS(aOutr[1]) + aOutr[2]
               aOutr := {aDH[1], aDH[2], cSt}
            EndIf
         Next nK
      Next nJ
   Next nI
Return IIf(Empty(aReal[1]), aOutr, aReal)

// Data da Jamef: "AAAA-MM-DDTHH:MM:SS" (visto na producao) ou "DD/MM/AAAA HH:MM" -> {data, "HH:MM"}
Static Function DataJm(cTxt)
   Local dD := CToD("")
   Local cH := ""
   cTxt := AllTrim(cTxt)
   If SubStr(cTxt, 3, 1) == "/"
      dD := SToD(SubStr(cTxt, 7, 4) + SubStr(cTxt, 4, 2) + SubStr(cTxt, 1, 2))
   Else
      dD := SToD(StrTran(Left(cTxt, 10), "-", ""))
   EndIf
   cH := SubStr(cTxt, 12, 5)
   If !(Len(cH) == 5 .and. SubStr(cH, 3, 1) == ":")
      cH := ""
   EndIf
Return {dD, cH}

// Linha "entrega detectada" na ZLH. "" = ok; senao o erro.
Static Function Detecta(jC, aEnt)
   Local cTxt := "NF " + SemZeros(jC["nf"]) + IIf(Empty(jC["serie"]), "", "/" + jC["serie"]) + ;
      ": a Jamef informou a entrega em " + Dmy(aEnt[1]) + IIf(Empty(aEnt[2]), "", " " + aEnt[2]) + " (falta a logistica confirmar)"
   Local cObs := "D|" + jC["nf"] + "|" + jC["serie"] + "|" + DToS(aEnt[1]) + "|" + aEnt[2] + "|" + Left(StrTran(aEnt[3], "|", " "), 60)
Return GravaLin(jC["pedido"], "JMENT", "Entrega na Jamef", "I", JE_ORIGEM, cTxt, cObs, {"", JE_USUAR})

// Verificacao concluida: linha JMEXEC (pedido em branco) com o resumo
Static Function Concluir(jPar, cOrig, nCons, nEnt)
   Local nTC  := nCons
   Local nTE  := nEnt
   Local aU   := {"", JE_USUAR}
   Local cTxt := ""
   If ValType(jPar["totais"]) == "J"
      nTC += NNum(jPar["totais"]["consultas"])
      nTE += NNum(jPar["totais"]["entregas"])
   EndIf
   If cOrig != "S"
      aU := Usuario()
   EndIf
   cTxt := "Concluida" + IIf(cOrig == "S", " (Schedule)", IIf(cOrig == "M", " (menu)", "")) + ": " + ;
      cValToChar(nTC) + " consulta(s), " + cValToChar(nTE) + " entrega(s) nova(s)"
Return GravaLin("", "JMEXEC", "Verificacao na Jamef", "I", IIf(cOrig == "S", JE_ORIGEM, "1"), cTxt, ;
   cOrig + "|" + cValToChar(nTC) + "|" + cValToChar(nTE), aU)

// Uma linha na ZLH. "" = ok; senao o erro.
Static Function GravaLin(cPed, cCampo, cTit, cAcao, cOrig, cTxt, cObs, aU)
   Local cErro  := ""
   Local oErr   := Nil
   Local lTrav  := .F.
   Local bErrAn := ErrorBlock({|oE| Break(oE) })
   Begin Sequence
      DbSelectArea("ZLH")
      RecLock("ZLH", .T.)
      lTrav := .T.
      ZLH->ZLH_FILIAL := FWxFilial("ZLH")
      ZLH->ZLH_PEDIDO := cPed
      ZLH->ZLH_ITEM   := ""
      ZLH->ZLH_DATA   := Date()
      ZLH->ZLH_HORA   := Time()
      ZLH->ZLH_ACAO   := cAcao
      ZLH->ZLH_ORIGEM := cOrig
      ZLH->ZLH_CAMPO  := cCampo
      ZLH->ZLH_TITULO := Left(cTit, TamSX3("ZLH_TITULO")[1])
      ZLH->ZLH_VALANT := ""
      ZLH->ZLH_VALNOV := Left(cTxt, TamSX3("ZLH_VALNOV")[1])
      ZLH->ZLH_OBS    := IIf(TamSX3("ZLH_OBS")[3] == "M", cObs, Left(cObs, TamSX3("ZLH_OBS")[1]))
      ZLH->ZLH_CODUSR := aU[1]
      ZLH->ZLH_USUARI := Left(aU[2], TamSX3("ZLH_USUARI")[1])
      ZLH->(MsUnlock())
      lTrav := .F.
   Recover Using oErr
      If lTrav
         ZLH->(MsUnlock())
      EndIf
      cErro := "historico nao gravado: " + TxtErro(oErr)
   End Sequence
   ErrorBlock(bErrAn)
Return cErro

// Ultima verificacao concluida (30 dias): {data, hora, usuario, resumo, origem}
Static Function Ultima(aErr)
   Local aR := Linhas("ultima verificacao", "SELECT ZLH_DATA, ZLH_HORA, ZLH_USUARI, ZLH_VALNOV, ZLH_ORIGEM FROM " + RetSqlName("ZLH") + ;
      " WHERE ZLH_FILIAL = ? AND ZLH_CAMPO = 'JMEXEC' AND ZLH_DATA >= ? AND D_E_L_E_T_ = ' ' " + ;
      "ORDER BY ZLH_DATA DESC, ZLH_HORA DESC, R_E_C_N_O_ DESC", {FWxFilial("ZLH"), DToS(Date() - 30)}, aErr)
   If Len(aR) == 0
      Return {CToD(""), "", "", "", ""}
   EndIf
Return {SToD(DtTxt(aR[1]["ZLH_DATA"])), AllTrim(SStr(aR[1]["ZLH_HORA"])), SStr(aR[1]["ZLH_USUARI"]), ;
   SStr(aR[1]["ZLH_VALNOV"]), SStr(aR[1]["ZLH_ORIGEM"])}

// Minutos desde a data/hora
Static Function Minutos(dD, cHora)
Return (Date() - dD) * 1440 + Int((Seconds() - Secs(cHora)) / 60)

// Data/hora (AAAA-MM-DD HH:MM) em que a tela pode verificar de novo
Static Function Libera(dD, cHora)
   Local nSeg := Secs(cHora) + JE_INTERV * 60
   Local dL   := dD + Int(nSeg / 86400)
   nSeg := Mod(nSeg, 86400)
Return Iso(dL) + " " + StrZero(Int(nSeg / 3600), 2) + ":" + StrZero(Int(Mod(nSeg, 3600) / 60), 2)

// ZLH com o ZLH_OBS (criado pelo usuario nas duas bases, fora do compatibilizador)
Static Function TemZlh()
   If !AliasInDic("ZLH")
      Return .F.
   EndIf
   DbSelectArea("ZLH")
Return ZLH->(FieldPos("ZLH_OBS")) > 0

// Expressao do ZLH_OBS na query, pelo tipo da coluna (memo real = BLOB/CLOB)
Static Function ObsCol(aErr)
   Local aR    := Linhas("tipo do ZLH_OBS", "SELECT DATA_TYPE FROM ALL_TAB_COLUMNS WHERE " + JE_OWNER + ;
      " AND TABLE_NAME = ? AND COLUMN_NAME = 'ZLH_OBS'", {AllTrim(RetSqlName("ZLH"))}, aErr)
   Local cTipo := ""
   If Len(aR) > 0
      cTipo := Upper(AllTrim(SStr(aR[1]["DATA_TYPE"])))
   EndIf
   If cTipo == "BLOB"
      Return "NVL(UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(ZLH_OBS, 2000, 1)), ' ')"
   ElseIf cTipo == "CLOB" .or. cTipo == "NCLOB"
      Return "NVL(DBMS_LOB.SUBSTR(ZLH_OBS, 2000, 1), ' ')"
   EndIf
Return "ZLH_OBS"

// Codigos da SA4 que sao a Jamef (mesma regra do RESTLOGREL)
Static Function TranspJam(aErr)
   Local aRet := {}
   Local aR   := Linhas("transportadoras", "SELECT A4_COD FROM " + RetSqlName("SA4") + ;
      " WHERE (A4_FILIAL = ? OR A4_FILIAL = ' ') AND D_E_L_E_T_ = ' ' " + ;
      "AND (A4_CGC LIKE ? OR UPPER(A4_NOME) LIKE '%JAMEF%' OR UPPER(A4_NREDUZ) LIKE '%JAMEF%')", ;
      {FWxFilial("SA4"), JE_RAIZ + "%"}, aErr)
   Local nI   := 0
   For nI := 1 to Len(aR)
      aAdd(aRet, AllTrim(SStr(aR[nI]["A4_COD"])))
   Next nI
Return aRet

// {codigo, nome} do usuario logado (menu ou tela)
Static Function Usuario()
   Local aU     := {"", "?"}
   Local bErrAn := ErrorBlock({|oE| Break(oE) })
   Begin Sequence
      aU[1] := AllTrim(RetCodUsr())
      aU[2] := Left(AllTrim(UsrRetName(aU[1])), 25)
   End Sequence
   ErrorBlock(bErrAn)
Return aU

// ---------------------------------------------------------------- apoio ----

Static Function Rotulo(jC)
Return "Pedido " + jC["pedido"] + " NF " + SemZeros(jC["nf"]) + IIf(Empty(jC["serie"]), "", "/" + jC["serie"])

// "a|b|c" -> {"a", "b", "c"} (mantem os vazios)
Static Function Partes(cTxt)
   Local aRet := {}
   Local nP   := 0
   Do While .T.
      nP := At("|", cTxt)
      If nP == 0
         aAdd(aRet, cTxt)
         Exit
      EndIf
      aAdd(aRet, Left(cTxt, nP - 1))
      cTxt := SubStr(cTxt, nP + 1)
   EndDo
Return aRet

// Roda a consulta e devolve as linhas como objetos {COLUNA: valor cru}. Erro:
// vai para aErr, o cursor e fechado e volta {}.
Static Function Linhas(cNome, cQuery, aBinds, aErr)
   Local aRet    := {}
   Local cAl     := GetNextAlias()
   Local oStmt   := Nil
   Local jL      := Nil
   Local nI      := 0
   Local bErrOld := ErrorBlock({|oE| Break(oE) })
   Local oErr    := Nil
   Begin Sequence
      oStmt := FWExecStatement():New(cQuery)
      For nI := 1 to Len(aBinds)
         oStmt:SetString(nI, aBinds[nI])
      Next nI
      cAl := oStmt:OpenAlias(cAl)
      If Empty(cAl) .or. Select(cAl) == 0
         aAdd(aErr, cNome + ": consulta nao abriu")
      Else
         Do While !(cAl)->(Eof())
            jL := JsonObject():New()
            For nI := 1 to (cAl)->(FCount())
               jL[(cAl)->(FieldName(nI))] := (cAl)->(FieldGet(nI))
            Next nI
            aAdd(aRet, jL)
            (cAl)->(DbSkip())
         EndDo
         (cAl)->(DbCloseArea())
      EndIf
      oStmt:Destroy()
   Recover Using oErr
      If ValType(cAl) == "C" .and. Select(cAl) > 0
         (cAl)->(DbCloseArea())
      EndIf
      If ValType(oErr) == "O"
         aAdd(aErr, cNome + ": " + Left(TxtErro(oErr), 300))
      EndIf
   End Sequence
   ErrorBlock(bErrOld)
Return aRet

// Texto da Jamef (UTF-8) em ASCII
Static Function Ascii(cTxt)
   Local xD := DecodeUTF8(cTxt)
   Local cR := IIf(ValType(xD) == "C" .and. !Empty(xD), xD, cTxt)
   If FindFunction("FWNOACCENT")
      cR := FwNoAccent(cR)
   EndIf
Return cR

// Data da consulta (D ou "AAAAMMDD", conforme o driver) em "AAAAMMDD"
Static Function DtTxt(xV)
   If ValType(xV) == "D"
      Return DToS(xV)
   EndIf
Return AllTrim(SStr(xV))

Static Function Iso(dD)
   Local c := DToS(dD)
   If Empty(c)
      Return ""
   EndIf
Return Left(c, 4) + "-" + SubStr(c, 5, 2) + "-" + Right(c, 2)

// DD/MM/AAAA sem depender do SET DATE da thread (o Schedule pode estar em outro formato)
Static Function Dmy(dD)
Return StrZero(Day(dD), 2) + "/" + StrZero(Month(dD), 2) + "/" + StrZero(Year(dD), 4)

Static Function SimNao(xValor)
   Local cVal := Upper(AllTrim(cValToChar(xValor)))
   If Empty(cVal)
      Return ""
   EndIf
Return IIf(cVal $ "S|1|SIM", "SIM", "NAO")

Static Function SemZeros(cNum)
   Do While Len(cNum) > 1 .and. Left(cNum, 1) == "0"
      cNum := SubStr(cNum, 2)
   EndDo
Return cNum

Static Function Digitos(cTxt)
   Local cRet := ""
   Local nI   := 0
   For nI := 1 to Len(cTxt)
      If IsDigit(SubStr(cTxt, nI, 1))
         cRet += SubStr(cTxt, nI, 1)
      EndIf
   Next nI
Return cRet

Static Function TxtErro(oErr)
   If ValType(oErr) == "O"
      Return AllTrim(SStr(oErr:Description))
   EndIf
Return "erro sem descricao"

Static Function SStr(xV)
   If ValType(xV) == "C"
      Return xV
   EndIf
Return ""

Static Function NNum(xV)
   If ValType(xV) == "N"
      Return xV
   ElseIf ValType(xV) == "C" .and. !Empty(xV)
      Return Val(xV)
   EndIf
Return 0

Static Function ArrTxt(aTxt, cSep)
   Local cRet := ""
   Local nI   := 0
   For nI := 1 to Len(aTxt)
      cRet += IIf(nI > 1, cSep, "") + aTxt[nI]
   Next nI
Return cRet
