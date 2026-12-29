const dialog = document.querySelector('#authDialog');
const form = document.querySelector('#authForm');
const error = document.querySelector('#formError');
const title = document.querySelector('#authTitle');
const eyebrow = document.querySelector('#authEyebrow');
const submit = document.querySelector('#authSubmit');
const switchButton = document.querySelector('#switchAuth');
let loginMode = false;

function openAuth() {
  dialog.showModal();
  document.querySelector('input').focus();
}
function setMode(login) {
  loginMode = login;
  title.textContent = login ? 'Ravi de vous revoir.' : 'Créer votre compte.';
  eyebrow.textContent = login ? 'RETOUR PRO' : 'ACCÈS PRO';
  submit.textContent = login ? 'Se connecter ↗' : 'Continuer ↗';
  switchButton.textContent = login ? 'Créer un nouveau compte' : 'J’ai déjà un compte';
  error.textContent = '';
}
async function request(url, options = {}) {
  const response = await fetch(url, { headers: { 'content-type': 'application/json', ...(options.headers || {}) }, ...options });
  const data = response.status === 204 ? {} : await response.json();
  if (!response.ok) {
    const requestError = new Error(data.error || 'Une erreur est survenue.');
    requestError.code = data.code;
    throw requestError;
  }
  return data;
}
async function startCheckout() {
  try {
    const result = await request('/api/billing/checkout', { method: 'POST', body: '{}' });
    window.location.href = result.url;
  } catch (checkoutError) {
    error.textContent = checkoutError.code === 'PAYMENT_NOT_CONFIGURED'
      ? 'Compte créé. Le paiement SasPay doit encore être configuré par l’administrateur.'
      : checkoutError.message;
    openAuth();
  }
}
form.addEventListener('submit', async event => {
  event.preventDefault();
  error.textContent = '';
  const body = Object.fromEntries(new FormData(form));
  try {
    await request(loginMode ? '/api/auth/login' : '/api/auth/register', { method: 'POST', body: JSON.stringify(body) });
    dialog.close();
    if (loginMode) {
      window.alert('Connexion réussie. Votre espace Flutter Go est ouvert.');
    } else {
      await startCheckout();
    }
  } catch (formError) { error.textContent = formError.message; }
});
document.querySelector('#heroCta').addEventListener('click', openAuth);
document.querySelector('#priceCta').addEventListener('click', openAuth);
document.querySelector('#closingCta').addEventListener('click', openAuth);
document.querySelector('#loginLink').addEventListener('click', () => { setMode(true); openAuth(); });
document.querySelector('#closeDialog').addEventListener('click', () => dialog.close());
switchButton.addEventListener('click', () => setMode(!loginMode));
dialog.addEventListener('click', event => { if (event.target === dialog) dialog.close(); });
