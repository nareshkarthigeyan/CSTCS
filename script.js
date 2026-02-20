document.addEventListener('DOMContentLoaded', () => {
  const header = document.querySelector('.site-header');
  const nav = document.querySelector('.site-nav');
  const navToggle = document.querySelector('.mobile-nav-toggle');
  const navLinks = Array.from(document.querySelectorAll('.site-nav .nav-link'));

  const currentFile = (() => {
    const file = window.location.pathname.split('/').pop() || 'index.html';
    return file.toLowerCase();
  })();

  const isHomePage = currentFile === '' || currentFile === 'index.html';

  const setHeaderState = () => {
    if (!header) return;
    header.classList.toggle('scrolled', window.scrollY > 16);
  };

  const closeMobileNav = () => {
    if (!nav || !navToggle) return;
    nav.classList.remove('open');
    navToggle.classList.remove('active');
    navToggle.setAttribute('aria-expanded', 'false');
    document.body.classList.remove('no-scroll');
  };

  if (navToggle && nav) {
    navToggle.addEventListener('click', () => {
      const willOpen = !nav.classList.contains('open');
      nav.classList.toggle('open', willOpen);
      navToggle.classList.toggle('active', willOpen);
      navToggle.setAttribute('aria-expanded', String(willOpen));
      document.body.classList.toggle('no-scroll', willOpen);
    });

    navLinks.forEach((link) => {
      link.addEventListener('click', () => {
        if (window.innerWidth <= 920) closeMobileNav();
      });
    });

    document.addEventListener('click', (event) => {
      if (window.innerWidth > 920) return;
      if (!nav.classList.contains('open')) return;
      if (nav.contains(event.target) || navToggle.contains(event.target)) return;
      closeMobileNav();
    });

    window.addEventListener('resize', () => {
      if (window.innerWidth > 920) closeMobileNav();
    });
  }

  document.querySelectorAll('a[href^="#"]').forEach((anchor) => {
    anchor.addEventListener('click', (event) => {
      const targetId = anchor.getAttribute('href');
      if (!targetId || targetId === '#') return;
      const target = document.querySelector(targetId);
      if (!target) return;

      event.preventDefault();
      const headerOffset = header ? header.offsetHeight : 0;
      const top = target.getBoundingClientRect().top + window.pageYOffset - headerOffset + 1;
      window.scrollTo({ top, behavior: 'smooth' });
      if (history.pushState) history.pushState(null, '', targetId);
    });
  });

  const activateLink = (predicate) => {
    navLinks.forEach((link) => link.classList.remove('active'));
    const active = navLinks.find(predicate);
    if (active) active.classList.add('active');
  };

  if (isHomePage) {
    const sectionLinks = navLinks.filter((link) => {
      const href = link.getAttribute('href') || '';
      return href.startsWith('#') && href.length > 1;
    });

    const sections = sectionLinks
      .map((link) => {
        const id = link.getAttribute('href');
        return id ? document.querySelector(id) : null;
      })
      .filter(Boolean);

    const syncActiveSection = () => {
      const headerOffset = header ? header.offsetHeight : 0;
      const marker = window.scrollY + headerOffset + window.innerHeight * 0.25;
      let selectedId = '#home';

      sections.forEach((section) => {
        if (section.offsetTop <= marker) {
          selectedId = `#${section.id}`;
        }
      });

      activateLink((link) => (link.getAttribute('href') || '') === selectedId);
    };

    syncActiveSection();
    window.addEventListener('scroll', syncActiveSection);
    window.addEventListener('hashchange', syncActiveSection);
  } else if (currentFile === 'tattva.html') {
    activateLink((link) => (link.getAttribute('href') || '').toLowerCase().endsWith('tattva.html'));
  } else {
    const profilePages = ['ramesh.html', 'thirukkumaran.html', 'antony.html'];
    if (profilePages.includes(currentFile)) {
      activateLink((link) => (link.getAttribute('href') || '').includes('#team'));
    }
  }

  const revealItems = document.querySelectorAll('.reveal');
  if (revealItems.length) {
    const revealObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add('is-visible');
          observer.unobserve(entry.target);
        });
      },
      { threshold: 0.12 }
    );

    revealItems.forEach((item) => revealObserver.observe(item));
  }

  const statNumbers = document.querySelectorAll('.stat-number[data-count]');
  if (statNumbers.length) {
    const animateNumber = (element) => {
      if (element.dataset.counted === 'true') return;
      const target = Number.parseInt(element.dataset.count || '0', 10);
      if (Number.isNaN(target)) return;

      element.dataset.counted = 'true';
      const duration = 1600;
      const start = performance.now();

      const tick = (time) => {
        const progress = Math.min((time - start) / duration, 1);
        const eased = 1 - Math.pow(1 - progress, 3);
        element.textContent = String(Math.round(target * eased));
        if (progress < 1) requestAnimationFrame(tick);
      };

      requestAnimationFrame(tick);
    };

    const countObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          animateNumber(entry.target);
          observer.unobserve(entry.target);
        });
      },
      { threshold: 0.2 }
    );

    statNumbers.forEach((number) => {
      countObserver.observe(number);
      const rect = number.getBoundingClientRect();
      if (rect.top < window.innerHeight && rect.bottom > 0) {
        animateNumber(number);
      }
    });
  }

  const contactForm = document.getElementById('contactForm');
  if (contactForm) {
    contactForm.addEventListener('submit', (event) => {
      event.preventDefault();
      const submitBtn = contactForm.querySelector('button[type="submit"]');
      const label = submitBtn ? submitBtn.querySelector('.btn-label') : null;
      if (!submitBtn || !label) return;

      const originalText = label.textContent;
      submitBtn.disabled = true;
      label.textContent = 'Sending...';

      setTimeout(() => {
        label.textContent = 'Message Sent';
        setTimeout(() => {
          contactForm.reset();
          submitBtn.disabled = false;
          label.textContent = originalText;
        }, 1300);
      }, 900);
    });
  }

  setHeaderState();
  window.addEventListener('scroll', setHeaderState);
});
