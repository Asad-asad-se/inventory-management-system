(function () {
  var btn = document.getElementById('menuBtn');
  var side = document.getElementById('sidebar');
  var scrim = document.getElementById('scrim');
  if (!btn || !side || !scrim) return;

  function setOpen(open) {
    side.classList.toggle('open', open);
    scrim.classList.toggle('show', open);
    btn.setAttribute('aria-expanded', open ? 'true' : 'false');
  }
  btn.addEventListener('click', function () { setOpen(!side.classList.contains('open')); });
  scrim.addEventListener('click', function () { setOpen(false); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setOpen(false); });
  side.addEventListener('click', function (e) { if (e.target.closest('a')) setOpen(false); });
})();