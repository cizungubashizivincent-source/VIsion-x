// Force HTTPS in production (keep localhost for dev)
if (
  window.location.protocol === 'http:' &&
  window.location.hostname !== 'localhost' &&
  window.location.hostname !== '127.0.0.1'
) {
  const secureUrl = `https://${window.location.host}${window.location.pathname}${window.location.search}${window.location.hash}`;
  window.location.replace(secureUrl);
}

const observerOptions = {
  threshold: 0.1,
  rootMargin: '0px 0px -50px 0px'
};

const observer = new IntersectionObserver((entries) => {
  entries.forEach((entry) => {
    if (entry.isIntersecting) {
      entry.target.classList.add('animate-fade-in-up');
      observer.unobserve(entry.target);
    }
  });
}, observerOptions);

document.querySelectorAll('section').forEach((section) => {
  section.classList.add('reveal-target');
  observer.observe(section);
});

document.querySelectorAll('.service-card, .project-card, .testimonial-card').forEach((card) => {
  card.addEventListener('mouseenter', () => {
    card.style.transform = 'translateY(-7px) scale(1.01)';
  });

  card.addEventListener('mouseleave', () => {
    card.style.transform = 'translateY(0) scale(1)';
  });
});

const brandMark = document.querySelector('.brand-mark');
if (brandMark) {
  brandMark.addEventListener('click', () => {
    brandMark.classList.remove('brand-mark-clicked');
    void brandMark.offsetWidth;
    brandMark.classList.add('brand-mark-clicked');
  });
}

function animateCounter(element, target, suffix = '') {
  let current = 0;
  const increment = target / 100;

  const timer = setInterval(() => {
    current += increment;

    if (current >= target) {
      current = target;
      clearInterval(timer);
    }

    const safeValue = Number.isInteger(target) ? Math.floor(current) : current.toFixed(1);
    element.textContent = `${safeValue}${suffix}`;
  }, 20);
}

const metricsObserver = new IntersectionObserver((entries) => {
  entries.forEach((entry) => {
    if (!entry.isIntersecting) {
      return;
    }

    const strong = entry.target.querySelector('strong');
    if (!strong) {
      return;
    }

    const raw = strong.textContent.trim();
    const number = parseFloat(raw.replace(/[^
\d.]/g, ''));
    const suffix = raw.includes('%') ? '%' : '';

    if (!Number.isNaN(number)) {
      animateCounter(strong, number, suffix);
      metricsObserver.unobserve(entry.target);
    }
  });
}, { threshold: 0.5 });

document.querySelectorAll('.hero-stats div').forEach((metric) => {
  metricsObserver.observe(metric);
});

const form = document.querySelector('.contact-form');
if (form) {
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const submitBtn = form.querySelector('button[type="submit"]');

    submitBtn.textContent = 'Envoi en cours...';
    submitBtn.disabled = true;

    setTimeout(() => {
      submitBtn.textContent = 'Envoye';
      submitBtn.style.background = 'linear-gradient(135deg, #17c964, #0e9f6e)';

      setTimeout(() => {
        alert('Merci. Votre demande a ete envoyee, nous vous recontactons rapidement.');
        form.reset();
        submitBtn.textContent = 'Envoyer';
        submitBtn.disabled = false;
        submitBtn.style.background = '';
      }, 900);
    }, 1400);
  });

  form.querySelectorAll('input, textarea').forEach((field) => {
    field.addEventListener('focus', () => {
      field.parentElement.style.transform = 'scale(1.01)';
      field.parentElement.style.transition = 'transform 0.2s ease';
    });

    field.addEventListener('blur', () => {
      field.parentElement.style.transform = 'scale(1)';
    });
  });
}

document.querySelectorAll('a[href^="#"]').forEach((anchor) => {
  anchor.addEventListener('click', function onAnchorClick(e) {
    e.preventDefault();
    const target = document.querySelector(this.getAttribute('href'));
    if (target) {
      target.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  });
});

function createParticles() {
  const particlesContainer = document.createElement('div');
  particlesContainer.className = 'particles';
  particlesContainer.style.cssText = `
    position: fixed;
    inset: 0;
    pointer-events: none;
    z-index: -1;
  `;

  document.body.appendChild(particlesContainer);

  for (let i = 0; i < 26; i += 1) {
    const particle = document.createElement('div');
    particle.style.cssText = `
      position: absolute;
      width: 2px;
      height: 2px;
      background: rgba(45, 226, 230, 0.26);
      border-radius: 50%;
      left: ${Math.random() * 100}%;
      top: ${Math.random() * 100}%;
      animation: floatParticle ${Math.random() * 10 + 11}s linear infinite;
    `;
    particlesContainer.appendChild(particle);
  }
}

const style = document.createElement('style');
style.textContent = `
  @keyframes floatParticle {
    0% { transform: translateY(0px) rotate(0deg); opacity: 0; }
    10% { opacity: 1; }
    90% { opacity: 1; }
    100% { transform: translateY(-100vh) rotate(360deg); opacity: 0; }
  }
`;
document.head.appendChild(style);

window.addEventListener('load', () => {
  createParticles();
});

document.addEventListener('DOMContentLoaded', () => {
  document.body.style.opacity = '0';

  const yearSlot = document.querySelector('#year');
  if (yearSlot) {
    yearSlot.textContent = String(new Date().getFullYear());
  }

  setTimeout(() => {
    document.body.style.transition = 'opacity 0.55s ease-in-out';
    document.body.style.opacity = '1';
  }, 90);
});
