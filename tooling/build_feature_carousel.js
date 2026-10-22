const fs = require('fs');
const path = require('path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const outputDir = path.join(
  root,
  'store_assets/social/instagram/feature-carousel-v1',
);
const backgroundPath = path.join(
  root,
  'store_assets/social/instagram/sources/aurora-reveal-bg.png',
);
const logoPath = path.join(
  root,
  'assets/branding/wanderlust-stacked-wordmark-white-v4.png',
);
const framePath = path.join(
  root,
  'store_assets/mockups/iphone-18-pro-max-magenta-screen.png',
);
const screenshotDir = path.join(root, 'store_assets/app_store/iphone_6_9/tr');

const width = 1080;
const height = 1350;

function svgBuffer(markup) {
  return Buffer.from(markup);
}

async function background() {
  return sharp(backgroundPath)
    .resize(width, height, { fit: 'cover', position: 'centre' })
    .png()
    .toBuffer();
}

async function logo(targetWidth) {
  return sharp(logoPath).resize({ width: targetWidth }).png().toBuffer();
}

async function buildPhone(screenFile) {
  const { data, info } = await sharp(framePath)
    .ensureAlpha()
    .raw()
    .toBuffer({ resolveWithObject: true });

  for (let index = 0; index < data.length; index += 4) {
    const red = data[index];
    const green = data[index + 1];
    const blue = data[index + 2];
    const isMagenta =
      red > 80 &&
      blue > 80 &&
      red > green * 1.5 &&
      blue > green * 1.4 &&
      data[index + 3] > 180;
    if (isMagenta) data[index + 3] = 0;
  }

  const frame = await sharp(data, { raw: info }).png().toBuffer();
  const screenWidth = 638;
  const screenHeight = 1375;
  const mask = svgBuffer(`
    <svg width="${screenWidth}" height="${screenHeight}" xmlns="http://www.w3.org/2000/svg">
      <rect width="${screenWidth}" height="${screenHeight}" rx="86" fill="white"/>
    </svg>
  `);
  const screen = await sharp(path.join(screenshotDir, screenFile))
    .resize(screenWidth, screenHeight, { fit: 'cover', position: 'centre' })
    .composite([{ input: mask, blend: 'dest-in' }])
    .png()
    .toBuffer();

  return sharp({
    create: {
      width: info.width,
      height: info.height,
      channels: 4,
      background: { r: 0, g: 0, b: 0, alpha: 0 },
    },
  })
    .composite([
      { input: screen, left: 193, top: 81 },
      { input: frame, left: 0, top: 0 },
    ])
    .trim({ background: { r: 0, g: 0, b: 0, alpha: 0 } })
    .png()
    .toBuffer();
}

async function sizedPhone(screenFile, targetWidth, rotation = 0) {
  const phone = await buildPhone(screenFile);
  let image = sharp(phone).resize({ width: targetWidth });
  if (rotation !== 0) {
    image = image.rotate(rotation, {
      background: { r: 0, g: 0, b: 0, alpha: 0 },
    });
  }
  return image.png().toBuffer();
}

async function shadowFor(image, blur = 24) {
  return sharp(image).tint('#000000').blur(blur).png().toBuffer();
}

function textLines(lines, x, startY, size, lineHeight, anchor = 'start') {
  return lines
    .map(
      (line, index) =>
        `<text x="${x}" y="${startY + index * lineHeight}" ` +
        `text-anchor="${anchor}" fill="#ffffff" font-size="${size}" ` +
        `font-weight="800">${line}</text>`,
    )
    .join('\n');
}

function subtitleLines(lines, x, startY, anchor = 'start') {
  return lines
    .map(
      (line, index) =>
        `<text x="${x}" y="${startY + index * 38}" ` +
        `text-anchor="${anchor}" fill="#bfd0df" font-size="27" ` +
        `font-weight="400">${line}</text>`,
    )
    .join('\n');
}

async function buildCover(bg, brand) {
  const leftPhone = await sizedPhone('03-smart-routes.png', 300, -7);
  const centrePhone = await sizedPhone('01-discover-map.png', 360);
  const rightPhone = await sizedPhone('07-travel-passport.png', 300, 7);
  const centreShadow = await shadowFor(centrePhone);

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.50"/>
          <stop offset="0.48" stop-color="#031426" stop-opacity="0.08"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.82"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="360" y="202" width="360" height="52" rx="26" fill="#071d2e" fill-opacity="0.86" stroke="#20d6df" stroke-width="2"/>
        <text x="540" y="236" fill="#55e8e6" font-size="21" font-weight="700" letter-spacing="5">GERÇEK EKRANLAR</text>
        <text x="540" y="332" fill="#ffffff" font-size="65" font-weight="800">WANDERLUST’TA</text>
        <text x="540" y="406" fill="#ffffff" font-size="65" font-weight="800">SENİ NELER BEKLİYOR?</text>
        <rect x="110" y="1162" width="860" height="106" rx="48" fill="#061a2b" fill-opacity="0.94" stroke="#1bcfdd" stroke-width="2"/>
        <text x="540" y="1207" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="4">KEŞFET • PLANLA • HATIRLA</text>
        <text x="540" y="1247" fill="#ffffff" font-size="27" font-weight="700">Kaydır ve özellikleri keşfet</text>
        <text x="1010" y="1300" fill="#89a2b8" font-size="19" text-anchor="end">01 / 07</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 340, top: 55 },
      { input: leftPhone, left: 8, top: 548 },
      { input: rightPhone, left: 772, top: 548 },
      { input: centreShadow, left: 353, top: 468, opacity: 0.55 },
      { input: centrePhone, left: 338, top: 445 },
    ])
    .png()
    .toFile(path.join(outputDir, '01-wanderlust-features-cover.png'));
}

const featureSlides = [
  {
    number: 2,
    slug: 'discover-map',
    file: '01-discover-map.png',
    title: ['HARİTADA', 'KEŞFET'],
    subtitle: [
      'Tarihi yerlerden plajlara,',
      'keşfetmeye değer noktaları',
      'tek haritada bul.',
    ],
    label: 'YER KEŞFİ',
  },
  {
    number: 3,
    slug: 'smart-routes',
    file: '03-smart-routes.png',
    title: ['AKILLI', 'ROTALAR'],
    subtitle: [
      'Başlangıç noktanı seç.',
      'Gününe uygun rota önerilerini',
      'kolayca keşfet.',
    ],
    label: 'ROTA ÖNERİLERİ',
  },
  {
    number: 4,
    slug: 'trip-plan',
    file: '05-trip-plan.png',
    title: ['GEZİ PLANINI', 'OLUŞTUR'],
    subtitle: [
      'Günlerini planla, duraklarını',
      'sırala ve günlük rotanı',
      'navigasyonda aç.',
    ],
    label: 'GEZİ PLANIM',
  },
  {
    number: 5,
    slug: 'smart-packing',
    file: '06-smart-packing.png',
    title: ['AKILLI', 'BAVUL'],
    subtitle: [
      'Rotana göre hazırlanan',
      'kişisel kontrol listesiyle',
      'eksiksiz hazırlan.',
    ],
    label: 'HAZIRLIK LİSTESİ',
  },
  {
    number: 6,
    slug: 'travel-passport',
    file: '07-travel-passport.png',
    title: ['SEYAHAT', 'PASAPORTUN'],
    subtitle: [
      'Gezdiğin ülkeleri, şehirleri',
      've başarılarını tek yerde',
      'biriktir.',
    ],
    label: 'ANILAR VE BAŞARILAR',
  },
];

async function buildFeatureSlide(bg, brand, slide) {
  const phone = await sizedPhone(slide.file, 510, 2);
  const phoneShadow = await shadowFor(phone);
  const title = textLines(slide.title, 66, 376, 59, 68);
  const subtitle = subtitleLines(slide.subtitle, 68, 570);
  const index = String(slide.number).padStart(2, '0');

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="#031426" stop-opacity="0.90"/>
          <stop offset="0.52" stop-color="#031426" stop-opacity="0.58"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.20"/>
        </linearGradient>
        <linearGradient id="bottom" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0.5" stop-color="#031426" stop-opacity="0"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.72"/>
        </linearGradient>
      </defs>
      <rect width="650" height="${height}" fill="url(#shade)"/>
      <rect width="${width}" height="${height}" fill="url(#bottom)"/>
      <rect x="48" y="245" width="500" height="640" rx="44" fill="#061a2b" fill-opacity="0.62" stroke="#1bcfdd" stroke-opacity="0.38"/>
      <rect x="66" y="286" width="298" height="48" rx="24" fill="#0b2638" fill-opacity="0.96" stroke="#20d6df" stroke-opacity="0.78"/>
      <g font-family="Arial, Helvetica, sans-serif">
        <text x="215" y="318" fill="#55e8e6" font-size="18" font-weight="700" text-anchor="middle" letter-spacing="3">${slide.label}</text>
        ${title}
        ${subtitle}
        <line x1="68" y1="742" x2="310" y2="742" stroke="#14cfdd" stroke-width="4" stroke-linecap="round"/>
        <circle cx="68" cy="742" r="8" fill="#14cfdd"/>
        <text x="68" y="810" fill="#ffffff" font-size="22" font-weight="700" letter-spacing="3">WANDERLUST TRAVEL GUIDE</text>
        <text x="68" y="848" fill="#90a7ba" font-size="21">Yakında iOS ve Android’de</text>
        <text x="1010" y="1300" fill="#89a2b8" font-size="19" text-anchor="end">${index} / 07</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 66, top: 57 },
      { input: phoneShadow, left: 558, top: 286, opacity: 0.55 },
      { input: phone, left: 540, top: 265 },
    ])
    .png()
    .toFile(path.join(outputDir, `${index}-${slide.slug}.png`));
}

async function buildClosing(bg, brand) {
  const leftPhone = await sizedPhone('02-place-detail.png', 350, -6);
  const rightPhone = await sizedPhone('04-route-map.png', 350, 6);
  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.48"/>
          <stop offset="0.55" stop-color="#031426" stop-opacity="0.12"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.92"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <text x="540" y="282" fill="#ffffff" font-size="60" font-weight="800">SEN EN ÇOK HANGİSİNİ</text>
        <text x="540" y="352" fill="#ffffff" font-size="60" font-weight="800">DENEMEK İSTERSİN?</text>
        <text x="540" y="405" fill="#bfd0df" font-size="28">Yorumlarda bizimle paylaş.</text>
        <rect x="125" y="1090" width="830" height="146" rx="48" fill="#061a2b" fill-opacity="0.95" stroke="#1bcfdd" stroke-width="2"/>
        <text x="540" y="1140" fill="#55e8e6" font-size="20" font-weight="700" letter-spacing="5">ÇOK YAKINDA</text>
        <text x="540" y="1193" fill="#ffffff" font-size="33" font-weight="800">iOS ve Android’de</text>
        <text x="1010" y="1300" fill="#89a2b8" font-size="19" text-anchor="end">07 / 07</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 340, top: 55 },
      { input: leftPhone, left: 185, top: 455 },
      { input: rightPhone, left: 545, top: 455 },
    ])
    .png()
    .toFile(path.join(outputDir, '07-which-feature-closing.png'));
}

async function main() {
  await fs.promises.mkdir(outputDir, { recursive: true });
  const bg = await background();
  const brand = await logo(400);
  await buildCover(bg, brand);
  for (const slide of featureSlides) {
    await buildFeatureSlide(bg, brand, slide);
  }
  await buildClosing(bg, brand);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
