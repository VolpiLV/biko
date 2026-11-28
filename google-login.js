// Login com o Google.
// O app (ou o site) abre a escolha de conta do próprio Google e recebe um "ID token":
// um papel assinado pelo Google dizendo "esta pessoa é dona deste e-mail".
// Aqui o servidor confere a assinatura e para quem o token foi emitido (o nosso Client ID).
//
// Configuração: variável GOOGLE_CLIENT_ID com o "ID do cliente" do tipo Aplicativo da Web
// (console.cloud.google.com > APIs e serviços > Credenciais). Pode ter mais de um, separados por vírgula;
// o primeiro é o que o app e o site usam. Sem a variável, o login com Google fica desligado (503).
const { OAuth2Client } = require('google-auth-library');

const clientIds = () =>
  String(process.env.GOOGLE_CLIENT_ID || '').split(',').map((s) => s.trim()).filter(Boolean);

let oauth = null;
let verificador = null; // só nos testes: substitui a conferência com o Google

const ligado = () => !!verificador || clientIds().length > 0;
const clientIdWeb = () => clientIds()[0] || null;

/** Confere o ID token. Devolve { sub, email, email_verified, name } ou lança erro. */
async function verificar(idToken) {
  if (verificador) return verificador(idToken);
  oauth ||= new OAuth2Client();
  const ticket = await oauth.verifyIdToken({ idToken, audience: clientIds() });
  const p = ticket.getPayload() || {};
  return { sub: p.sub, email: p.email, email_verified: p.email_verified === true, name: p.name };
}

function usarVerificador(fn) { verificador = fn; }

module.exports = { ligado, clientIdWeb, verificar, usarVerificador };
