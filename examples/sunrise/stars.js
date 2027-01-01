for (let n = 0; n < 90; n++) {
  const star = document.createElement('i');
  const size = 1 + Math.random() * 2;
  Object.assign(star.style, {
    left: Math.random() * 100 + 'vw', top: Math.random() * 47 + 'vh',
    width: size + 'px', height: size + 'px', animationDelay: -Math.random() * 10 + 's'
  });
  document.body.append(star);
}
