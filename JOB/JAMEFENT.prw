#include "totvs.ch"

// ============================================================================
// JAMEFENT - data de entrega automatica dos envios pela Jamef (03/12/2026,
// pedido do usuario: "pode seguir com o job do logrel").
//
// Para cada envio da Jamef que JA SAIU e ainda esta SEM data de entrega, consulta
// o rastreio na Jamef (U_JAMEFRAS, fonte JAMEFAPI.tlpp do projeto da Jamef) e,
// quando acha o evento de entrega, grava a data:
//   - envio principal (1a NF do pedido): C5_ZDTENTR;
//   - envios parciais (NFs seguintes, tabela ZLE): ZLE_DTENTR.
// Cada data gravada vira uma linha no historico da logistica (ZLH), com
// ZLH_ORIGEM = "4" (a tela mostra "Jamef automatico") e usuario "JOB JAMEF".
//
// Quem entra (filial aberta):
//   - envio com data de envio nos ultimos JE_DIAS dias e sem data de entrega;
//   - transportadora Jamef (SA4: raiz do CNPJ JE_RAIZ ou "JAMEF" no nome) no
//     pedido (C5_TRANSP) ou na NF (F2_TRANSP); no envio parcial, a da ZLE;
//   - envio principal: fora se o pedido tem retorno (C5_ZDTRET), reentrega
//     (C5_ZREENTR = SIM: a data final e a nova entrega, decisao da logistica) ou
//     esta finalizado sem entrega (ultima linha FINALIZ da ZLH = "Sim").
// Entrega = evento com codigoOcorrencia "01" (padrao Proceda; visto na producao
// da Jamef em 03/12/2026: ENTREGA REALIZADA NORMALMENTE e DOCUMENTO ASSINADO,
// ambos 01) ou com "ENTREGA REALIZADA" no texto. Vale a data do 1o desses eventos.
// Nao grava se a entrega for anterior a data de envio gravada nem futura: vai
// para os avisos do resumo, para a logistica conferir.
// Nunca sobrescreve: confere de novo, com o registro travado, que a data de
// entrega continua vazia (alguem pode ter preenchido pela tela).
//
// Limite da Jamef: 1 consulta de rastreio a cada 2 s por IP (o mesmo IP da tela
// LOGRASTRO). O job espera JE_PAUSA ms entre as consultas, faz no maximo JE_MAX
// por execucao (os envios mais antigos primeiro) e para no primeiro 429.
//
// Como rodar:
//   - Schedule (SIGACFG): rotina JAMEFENT por empresa/filial, sem perguntas.
//     Sugestao: 3 vezes ao dia (ex.: 08:00, 12:00, 17:00).
//   - Menu: U_JAMEFENT roda na filial aberta e mostra o resumo.
//   - Sem tela: U_JAMEFENC() devolve o resumo em texto.
// So uma execucao por filial ao mesmo tempo (LockByName).
// Fonte em ASCII puro.
// ============================================================================

#define JE_DIAS   90
#define JE_MAX    100
#define JE_PAUSA  2100
#define JE_RAIZ   "20147617"
#define JE_ORIGEM "4"
#define JE_USUAR  "JOB JAMEF"

/*/{Protheus.doc} JAMEFENT
Grava a data de entrega dos envios da Jamef (ver o cabecalho do fonte).
No Schedule: rotina JAMEFENT por empresa/filial. Pelo menu: filial aberta, com resumo.
@type function
@author Romulo Garcia
@since 03/12/2026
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
      cLog := U_JAMEFENC()
      ConOut("[JAMEFENT " + cEmpAnt + "/" + cFilAnt + "] " + StrTran(cLog, CRLF, " | "))
   Else
      FWMsgRun(, {|| cLog := U_JAMEFENC() }, "JAMEFENT", "Consultando a Jamef (1 nota a cada 2 segundos)...")
      Aviso("JAMEFENT - entregas da Jamef", cLog, {"Ok"}, 3)
   EndIf
   If lEnv
      RpcClearEnv()
   EndIf
Return

/*/{Protheus.doc} JAMEFENC
Roda a atualizacao na filial aberta, sem tela, e devolve o resumo em texto.
@type function
@author Romulo Garcia
@since 03/12/2026
@return character, resumo
/*/
User Function JAMEFENC()
   Local cLog  := ""
   Local cTrav := "JAMEFENT" + cEmpAnt + cFilAnt
   If LockByName(cTrav, .T., .F.)
      cLog := Atualizar()
      UnLockByName(cTrav, .T., .F.)
   Else
      cLog := "Outra atualizacao das entregas da Jamef esta rodando nesta filial."
   EndIf
Return cLog

// Rotina sem perguntas no Schedule
Static Function SchedDef()
Return {"P", "PARAMDEF", "", {}, ""}

Static Function Atualizar()
   Local cLog    := ""
   Local aErr    := {}
   Local aAviso  := {}
   Local aGrav   := {}
   Local aCand   := {}
   Local aJam    := {}
   Local cCnpj   := ""
   Local cErroJ  := ""
   Local jF      := Nil
   Local jR      := Nil
   Local nI      := 0
   Local nCons   := 0
   Local nTrans  := 0
   Local nSemDad := 0
   Local nFalhas := 0
   Local nStatus := 0
   Local lParou  := .F.
   Local cParou  := ""
   Local aEnt    := {}
   Local dEnt    := CToD("")
   Local cRes    := ""
   Local bErrOld := ErrorBlock({|oE| Break(oE) })
   Local oErr    := Nil

   Begin Sequence
      If !FindFunction("U_JAMEFRAS")
         cLog := "A integracao com a Jamef (JAMEFAPI.tlpp) nao esta compilada neste ambiente."
         Break
      EndIf
      If SC5->(FieldPos("C5_ZDTENV")) == 0 .or. SC5->(FieldPos("C5_ZDTENTR")) == 0
         cLog := "Campos C5_ZDTENV/C5_ZDTENTR nao existem: rode o U_LOGRELUPD."
         Break
      EndIf
      cCnpj := Digitos(AllTrim(SM0->M0_CGC))
      aJam  := TranspJamef(aErr)
      If Len(aJam) == 0
         cLog := "Nenhuma transportadora Jamef na SA4 (raiz " + JE_RAIZ + " ou JAMEF no nome)."
         Break
      EndIf
      aCand := Candidatos(aJam, aErr)

      For nI := 1 to Len(aCand)
         If nCons >= JE_MAX
            cParou := "Parou no limite de " + cValToChar(JE_MAX) + " consultas: " + cValToChar(Len(aCand) - nI + 1) + " envios ficam para a proxima execucao."
            lParou := .T.
            Exit
         EndIf
         If nCons > 0
            Sleep(JE_PAUSA)
         EndIf
         jF := JsonObject():New()
         jF["documentoRemetente"] := cCnpj
         jF["numeroNotaFiscal"]   := SemZeros(AllTrim(aCand[nI]["nf"]))
         jF["serieNotaFiscal"]    := AllTrim(aCand[nI]["serie"])
         cErroJ := ""
         jR := U_JAMEFRAS(jF, @cErroJ)
         nCons++
         If ValType(jR) != "J"
            nFalhas++
            aAdd(aErr, Rotulo(aCand[nI]) + ": " + Ascii(cErroJ))
            // sem token, sem configuracao ou Jamef fora: nao adianta insistir
            If nFalhas >= 3
               cParou := "Parou depois de 3 falhas seguidas na Jamef."
               lParou := .T.
               Exit
            EndIf
            Loop
         EndIf
         nFalhas := 0
         nStatus := IIf(ValType(jR["status"]) == "N", jR["status"], 0)
         If nStatus == 429
            cParou := "Parou: a Jamef limitou as consultas (429). O resto fica para a proxima execucao."
            lParou := .T.
            Exit
         EndIf
         If nStatus == 404 .or. nStatus == 422
            nSemDad++
            Loop
         EndIf
         If nStatus < 200 .or. nStatus > 299
            aAdd(aErr, Rotulo(aCand[nI]) + ": Jamef HTTP " + cValToChar(nStatus) + " " + Ascii(SStr(jR["mensagem"])))
            Loop
         EndIf
         aEnt := Entrega(jR["dado"])
         If Empty(aEnt[1])
            nTrans++
            Loop
         EndIf
         dEnt := aEnt[1]
         If dEnt < SToD(aCand[nI]["dtenv"])
            aAdd(aAviso, Rotulo(aCand[nI]) + ": Jamef diz entregue em " + DToC(dEnt) + ", antes do envio gravado (" + DToC(SToD(aCand[nI]["dtenv"])) + "). Nao gravado.")
            Loop
         EndIf
         If dEnt > Date()
            aAdd(aAviso, Rotulo(aCand[nI]) + ": data de entrega da Jamef no futuro (" + DToC(dEnt) + "). Nao gravado.")
            Loop
         EndIf
         cRes := Gravar(aCand[nI], dEnt, aEnt[2])
         If Empty(cRes)
            aAdd(aGrav, Rotulo(aCand[nI]) + ": entregue em " + DToC(dEnt))
         Else
            aAdd(aAviso, Rotulo(aCand[nI]) + ": " + cRes)
         EndIf
      Next nI

      cLog := "Entregas da Jamef - " + DToC(Date()) + " " + Left(Time(), 5) + " (filial " + cFilAnt + ")" + CRLF + ;
         "Envios da Jamef sem data de entrega (envio nos ultimos " + cValToChar(JE_DIAS) + " dias): " + cValToChar(Len(aCand)) + CRLF + ;
         "Consultas na Jamef: " + cValToChar(nCons) + CRLF + ;
         "Datas de entrega gravadas: " + cValToChar(Len(aGrav)) + CRLF + ;
         "Ainda em transporte: " + cValToChar(nTrans) + CRLF + ;
         "Sem dados na Jamef (nota ainda nao registrada): " + cValToChar(nSemDad)
      If lParou
         cLog += CRLF + cParou
      EndIf
      If Len(aGrav) > 0
         cLog += CRLF + CRLF + "Gravadas:" + CRLF + ArrTxt(aGrav, CRLF)
      EndIf
      If Len(aAviso) > 0
         cLog += CRLF + CRLF + "Para conferir:" + CRLF + ArrTxt(aAviso, CRLF)
      EndIf
   Recover Using oErr
      cLog += CRLF + "ERRO: " + TxtErro(oErr)
   End Sequence
   ErrorBlock(bErrOld)
   If Len(aErr) > 0
      cLog += CRLF + CRLF + "Erros: " + ArrTxt(aErr, CRLF)
   EndIf
Return cLog

// Envios candidatos, mais antigos primeiro. Cada um: {tipo P|E, recno, pedido,
// nf, serie, dtenv (AAAAMMDD)}. P = principal (SC5), E = envio parcial (ZLE).
Static Function Candidatos(aJam, aErr)
   Local aRet   := {}
   Local aR     := {}
   Local aNf    := {}
   Local cDesde := DToS(Date() - JE_DIAS)
   Local cSC5   := RetSqlName("SC5")
   Local cQ     := ""
   Local aBind  := {}
   Local lRet   := SC5->(FieldPos("C5_ZDTRET")) > 0
   Local lRee   := SC5->(FieldPos("C5_ZREENTR")) > 0
   Local lZlh   := AliasInDic("ZLH")
   Local lZle   := AliasInDic("ZLE")
   Local jC     := Nil
   Local nI     := 0

   // ---- envio principal: SC5 ----
   cQ := "SELECT SC5.R_E_C_N_O_ AS REC, SC5.C5_NUM, SC5.C5_TRANSP, SC5.C5_ZDTENV" + ;
      IIf(lRee, ", SC5.C5_ZREENTR", "") + " FROM " + cSC5 + " SC5 " + ;
      "WHERE SC5.C5_FILIAL = ? AND SC5.D_E_L_E_T_ = ' ' AND SC5.C5_ZDTENV >= ? AND SC5.C5_ZDTENTR = ' ' " + ;
      IIf(lRet, "AND SC5.C5_ZDTRET = ' ' ", "")
   aBind := {FWxFilial("SC5"), cDesde}
   If lZlh
      cQ += "AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("ZLH") + " H WHERE H.ZLH_FILIAL = ? AND H.ZLH_PEDIDO = SC5.C5_NUM " + ;
         "AND H.ZLH_CAMPO = 'FINALIZ' AND H.D_E_L_E_T_ = ' ' AND RTRIM(H.ZLH_VALNOV) = 'Sim' " + ;
         "AND H.R_E_C_N_O_ = (SELECT MAX(H2.R_E_C_N_O_) FROM " + RetSqlName("ZLH") + " H2 WHERE H2.ZLH_FILIAL = H.ZLH_FILIAL " + ;
         "AND H2.ZLH_PEDIDO = H.ZLH_PEDIDO AND H2.ZLH_CAMPO = 'FINALIZ' AND H2.D_E_L_E_T_ = ' ')) "
      aAdd(aBind, FWxFilial("ZLH"))
   EndIf
   cQ += "ORDER BY SC5.C5_ZDTENV, SC5.C5_NUM"
   aR := Linhas("pedidos", cQ, aBind, aErr)
   For nI := 1 to Len(aR)
      If lRee .and. SimNao(aR[nI]["C5_ZREENTR"]) == "SIM"
         Loop
      EndIf
      aNf := NfPrincipal(aR[nI]["C5_NUM"], aErr)
      If Empty(aNf[1])
         Loop
      EndIf
      If aScan(aJam, AllTrim(SStr(aR[nI]["C5_TRANSP"]))) == 0 .and. aScan(aJam, aNf[3]) == 0
         Loop
      EndIf
      jC := JsonObject():New()
      jC["tipo"]   := "P"
      jC["recno"]  := NNum(aR[nI]["REC"])
      jC["pedido"] := SStr(aR[nI]["C5_NUM"])
      jC["nf"]     := aNf[1]
      jC["serie"]  := aNf[2]
      jC["dtenv"]  := DtTxt(aR[nI]["C5_ZDTENV"])
      aAdd(aRet, jC)
   Next nI

   // ---- envios parciais: ZLE ----
   If lZle
      aR := Linhas("envios", "SELECT R_E_C_N_O_ AS REC, ZLE_PEDIDO, ZLE_NF, ZLE_SERIE, ZLE_DTENV, ZLE_TRANSP FROM " + RetSqlName("ZLE") + ;
         " WHERE ZLE_FILIAL = ? AND D_E_L_E_T_ = ' ' AND ZLE_DTENV >= ? AND ZLE_DTENTR = ' ' ORDER BY ZLE_DTENV, ZLE_PEDIDO, ZLE_NF", ;
         {FWxFilial("ZLE"), cDesde}, aErr)
      For nI := 1 to Len(aR)
         If aScan(aJam, AllTrim(SStr(aR[nI]["ZLE_TRANSP"]))) == 0
            Loop
         EndIf
         jC := JsonObject():New()
         jC["tipo"]   := "E"
         jC["recno"]  := NNum(aR[nI]["REC"])
         jC["pedido"] := SStr(aR[nI]["ZLE_PEDIDO"])
         jC["nf"]     := AllTrim(SStr(aR[nI]["ZLE_NF"]))
         jC["serie"]  := AllTrim(SStr(aR[nI]["ZLE_SERIE"]))
         jC["dtenv"]  := DtTxt(aR[nI]["ZLE_DTENV"])
         aAdd(aRet, jC)
      Next nI
   EndIf
   aSort(aRet, , , {|a, b| a["dtenv"] + a["pedido"] < b["dtenv"] + b["pedido"]})
Return aRet

// 1a NF do pedido (a do envio principal): {doc, serie, transportadora}
Static Function NfPrincipal(cPedido, aErr)
   Local aR := Linhas("nf do pedido " + AllTrim(cPedido), ;
      "SELECT SF2.F2_DOC, SF2.F2_SERIE, SF2.F2_TRANSP FROM " + RetSqlName("SF2") + " SF2 " + ;
      "WHERE SF2.F2_FILIAL = ? AND SF2.D_E_L_E_T_ = ' ' AND EXISTS (SELECT 1 FROM " + RetSqlName("SD2") + " SD2 " + ;
      "WHERE SD2.D2_FILIAL = SF2.F2_FILIAL AND SD2.D2_DOC = SF2.F2_DOC AND SD2.D2_SERIE = SF2.F2_SERIE " + ;
      "AND SD2.D2_PEDIDO = ? AND SD2.D_E_L_E_T_ = ' ') ORDER BY SF2.F2_EMISSAO, SF2.F2_DOC", ;
      {FWxFilial("SF2"), cPedido}, aErr)
   If Len(aR) == 0
      Return {"", "", ""}
   EndIf
Return {AllTrim(SStr(aR[1]["F2_DOC"])), AllTrim(SStr(aR[1]["F2_SERIE"])), AllTrim(SStr(aR[1]["F2_TRANSP"]))}

// {data da entrega, texto do evento} do 1o evento de entrega; {CToD(""), ""} se nao entregue
Static Function Entrega(aDado)
   Local dMin  := CToD("")
   Local cTxt  := ""
   Local aRast := {}
   Local aEv   := {}
   Local jE    := Nil
   Local cSt   := ""
   Local cData := ""
   Local dE    := CToD("")
   Local nI    := 0
   Local nJ    := 0
   Local nK    := 0
   If ValType(aDado) != "A"
      Return {dMin, cTxt}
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
            cSt := Upper(Ascii(SStr(jE["status"])))
            If !(AllTrim(SStr(jE["codigoOcorrencia"])) == "01" .or. "ENTREGA REALIZADA" $ cSt)
               Loop
            EndIf
            cData := SStr(jE["data"])
            dE := SToD(StrTran(Left(cData, 10), "-", ""))
            If !Empty(dE) .and. (Empty(dMin) .or. dE < dMin)
               dMin := dE
               cTxt := AllTrim(cSt) + " " + DToC(dE) + IIf(Len(cData) >= 16, " " + SubStr(cData, 12, 5), "")
            EndIf
         Next nK
      Next nJ
   Next nI
Return {dMin, cTxt}

// Grava a data de entrega e o historico. "" = ok; senao o motivo de nao gravar.
Static Function Gravar(jC, dEnt, cEvento)
   Local cAlias := IIf(jC["tipo"] == "P", "SC5", "ZLE")
   Local cCampo := IIf(jC["tipo"] == "P", "C5_ZDTENTR", "ZLE_DTENTR")
   Local cTit   := IIf(jC["tipo"] == "P", "Data de entrega", "NF " + AllTrim(jC["nf"]) + " - Data de entrega")
   Local nPos   := 0
   Local cErr   := ""
   DbSelectArea(cAlias)
   (cAlias)->(DbGoTo(jC["recno"]))
   If (cAlias)->(Eof()) .or. (cAlias)->(Deleted())
      Return "registro nao encontrado (excluido?)."
   EndIf
   nPos := (cAlias)->(FieldPos(cCampo))
   If !(cAlias)->(SimpleLock())
      Return "em uso por outro usuario: fica para a proxima execucao."
   EndIf
   // alguem pode ter preenchido pela tela depois da consulta
   If !Empty((cAlias)->(FieldGet(nPos)))
      (cAlias)->(MsUnlock())
      Return "data de entrega ja preenchida por outro usuario."
   EndIf
   (cAlias)->(FieldPut(nPos, dEnt))
   If cAlias == "ZLE"
      ZLE->ZLE_CODUSR := ""
      ZLE->ZLE_USUARI := JE_USUAR
      ZLE->ZLE_DTALT  := Date()
      ZLE->ZLE_HRALT  := Time()
   EndIf
   (cAlias)->(MsUnlock())
   cErr := Historico(jC["pedido"], cCampo, cTit, dEnt, cEvento)
Return IIf(Empty(cErr), "", "data gravada, mas o historico falhou: " + cErr)

// Uma linha na ZLH, no formato da tela da logistica (GravaHists do RESTLOGREL)
Static Function Historico(cPedido, cCampo, cTit, dEnt, cEvento)
   Local cErro  := ""
   Local oErr   := Nil
   Local bErrAn := ErrorBlock({|oE| Break(oE) })
   Begin Sequence
      If !AliasInDic("ZLH")
         Break
      EndIf
      DbSelectArea("ZLH")
      RecLock("ZLH", .T.)
      ZLH->ZLH_FILIAL := FWxFilial("ZLH")
      ZLH->ZLH_PEDIDO := cPedido
      ZLH->ZLH_ITEM   := ""
      ZLH->ZLH_DATA   := Date()
      ZLH->ZLH_HORA   := Time()
      ZLH->ZLH_ACAO   := "A"
      ZLH->ZLH_ORIGEM := JE_ORIGEM
      ZLH->ZLH_CAMPO  := cCampo
      ZLH->ZLH_TITULO := Left(cTit, TamSX3("ZLH_TITULO")[1])
      ZLH->ZLH_VALANT := ""
      ZLH->ZLH_VALNOV := Left(StrZero(Day(dEnt), 2) + "/" + StrZero(Month(dEnt), 2) + "/" + StrZero(Year(dEnt), 4) + ;
         " (Jamef: " + cEvento + ")", TamSX3("ZLH_VALNOV")[1])
      ZLH->ZLH_CODUSR := ""
      ZLH->ZLH_USUARI := JE_USUAR
      ZLH->(MsUnlock())
   Recover Using oErr
      cErro := TxtErro(oErr)
   End Sequence
   ErrorBlock(bErrAn)
Return cErro

// Codigos da SA4 que sao a Jamef (mesma regra do RESTLOGREL)
Static Function TranspJamef(aErr)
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

// ---------------------------------------------------------------- apoio ----

Static Function Rotulo(jC)
Return "Pedido " + AllTrim(jC["pedido"]) + " NF " + SemZeros(AllTrim(jC["nf"])) + IIf(Empty(jC["serie"]), "", "/" + AllTrim(jC["serie"]))

// Roda a consulta e devolve as linhas como objetos {COLUNA: valor cru}. Erro:
// vai para aErr, o cursor e fechado e volta {}. (mesmo do VSHISTJOB)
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
         Break
      EndIf
      Do While !(cAl)->(Eof())
         jL := JsonObject():New()
         For nI := 1 to (cAl)->(FCount())
            jL[(cAl)->(FieldName(nI))] := (cAl)->(FieldGet(nI))
         Next nI
         aAdd(aRet, jL)
         (cAl)->(DbSkip())
      EndDo
      (cAl)->(DbCloseArea())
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
