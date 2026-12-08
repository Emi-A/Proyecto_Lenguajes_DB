const filtro = document.querySelector('#filtro');
if (filtro) filtro.addEventListener('input', () => {
  const texto = filtro.value.toLocaleLowerCase('es');
  document.querySelectorAll('#registros tbody tr').forEach(fila => {
    fila.hidden = !fila.textContent.toLocaleLowerCase('es').includes(texto);
  });
});

document.querySelectorAll('form[data-confirm]').forEach(form => {
  form.addEventListener('submit', event => {
    if (!window.confirm(form.dataset.confirm)) event.preventDefault();
  });
});
