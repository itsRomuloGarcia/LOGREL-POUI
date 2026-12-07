// Roda antes da protheus-lib-core (importado primeiro no main.ts).
//
// 07/12/2026: depois da atualizacao do Protheus da homologacao, o FwCallApp passou
// a gravar "fw-cookies-enabled" = 1 no sessionStorage (login por cookie). Nesse
// modo a lib tira o ERPTOKEN do sessionStorage na abertura (retainErpToken), deixa
// o token so dentro dela e conta com um cookie HttpOnly da porta do webapp. A tela
// chama o REST por URL absoluta em outra porta (restLogrel, :10557), sem cookie e
// sem Bearer: tudo voltava 401 ("ERPTOKEN presente: nao" no Diagnostico).
// Tirando a marca antes de a lib ler, ela segue o modelo de antes: Bearer com o
// ERPTOKEN da sessao e renovacao pelo refresh_token (token.interceptor.ts).

export interface SessaoNaAbertura {
  /** valor de fw-cookies-enabled que o Protheus mandou (null = nao mandou) */
  modoCookie: string | null;
  /** o ERPTOKEN estava no sessionStorage quando a tela abriu */
  tokenNaAbertura: boolean;
}

const MARCA_COOKIE = 'fw-cookies-enabled';

function preparar(): SessaoNaAbertura {
  try {
    const modoCookie = sessionStorage.getItem(MARCA_COOKIE);
    const tokenNaAbertura = !!sessionStorage.getItem('ERPTOKEN');
    if (modoCookie !== null) sessionStorage.removeItem(MARCA_COOKIE);
    return { modoCookie, tokenNaAbertura };
  } catch {
    return { modoCookie: null, tokenNaAbertura: false };
  }
}

export const sessaoNaAbertura: SessaoNaAbertura = preparar();
