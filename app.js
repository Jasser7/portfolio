(function () {
  var html = document.documentElement;
  var toggle = document.getElementById('langToggle');
  var metaDesc = document.querySelector('meta[name="description"]');
  var titleAr = 'جاسر رمضان — مطوّر تطبيقات فلاتر | Jasser Ramadan';
  var titleEn = 'Jasser Ramadan — Flutter Developer';
  var descAr = metaDesc ? metaDesc.getAttribute('content') : '';
  var descEn = 'Jasser Ramadan, Flutter developer: complete Arabic apps that work offline, from idea to release. Work, CV and services.';

  // Remember the Arabic text of every translatable node the first time.
  var nodes = Array.prototype.slice.call(document.querySelectorAll('[data-en]'));
  nodes.forEach(function (node) {
    if (!node.hasAttribute('data-ar')) node.setAttribute('data-ar', node.textContent);
  });

  function apply(lang) {
    var en = lang === 'en';
    html.setAttribute('lang', en ? 'en' : 'ar');
    html.setAttribute('dir', en ? 'ltr' : 'rtl');
    nodes.forEach(function (node) {
      node.textContent = node.getAttribute(en ? 'data-en' : 'data-ar');
    });
    document.title = en ? titleEn : titleAr;
    if (metaDesc) metaDesc.setAttribute('content', en ? descEn : descAr);
    if (toggle) {
      toggle.querySelector('.lang__current').textContent = en ? 'ع' : 'EN';
      toggle.setAttribute('aria-label', en ? 'التبديل إلى العربية' : 'Switch to English');
    }
    try { localStorage.setItem('portfolio-lang', en ? 'en' : 'ar'); } catch (e) {}
  }

  var stored = 'ar';
  try {
    stored = new URLSearchParams(location.search).get('lang') || localStorage.getItem('portfolio-lang') || 'ar';
  } catch (e) {}
  apply(stored);

  if (toggle) {
    toggle.addEventListener('click', function () {
      apply(html.getAttribute('lang') === 'en' ? 'ar' : 'en');
    });
  }
})();
