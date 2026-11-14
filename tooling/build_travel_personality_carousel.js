const fs = require('fs');
const path = require('path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const outputDir = path.join(
  root,
  'store_assets/social/instagram/travel-personality-v1',
);
const screenshotDir = path.join(root, 'store_assets/google_play/phone/tr');
const achievementDir = path.join(root, 'assets/achievements');
const logoPath = path.join(
  root,
  'assets/branding/wanderlust-stacked-wordmark-white-v4.png',
);
const revealBackground = path.join(
  root,
  'store_assets/social/instagram/sources/aurora-reveal-bg.png',
);

const width = 1080;
const height = 1350;

function svgBuffer(markup) {
  return Buffer.from(markup);
}

async function logo(targetWidth) {
  return sharp(logoPath).resize({ width: targetWidth }).png().toBuffer();
}

async function background(file, position = 'centre') {
  return sharp(file)
    .resize(width, height, { fit: 'cover', position })
    .modulate({ brightness: 0.72, saturation: 1.08 })
    .blur(0.5)
    .png()
    .toBuffer();
}

async function roundedScreenshot(file, targetWidth = 390) {
  const targetHeight = Math.round((targetWidth * 2856) / 1280);
  const mask = svgBuffer(`
    <svg width="${targetWidth}" height="${targetHeight}" xmlns="http://www.w3.org/2000/svg">
      <rect width="${targetWidth}" height="${targetHeight}" rx="54" fill="#fff"/>
    </svg>
  `);
  return sharp(path.join(screenshotDir, file))
    .resize(targetWidth, targetHeight, { fit: 'cover' })
    .composite([{ input: mask, blend: 'dest-in' }])
    .png()
    .toBuffer();
}

async function screenshotShadow(image) {
  return sharp(image).tint('#000814').blur(28).png().toBuffer();
}

function categoryIcon(type, x, y, color, scale = 1) {
  const transform = `translate(${x} ${y}) scale(${scale})`;
  const common = `fill="none" stroke="${color}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"`;
  if (type === 'history') {
    return `<g transform="${transform}" ${common}>
      <path d="M-54 -27 L0 -58 L54 -27"/><path d="M-58 -18 H58"/>
      <path d="M-45 -10 V42 M-15 -10 V42 M15 -10 V42 M45 -10 V42"/>
      <path d="M-60 52 H60 M-68 64 H68"/>
    </g>`;
  }
  if (type === 'sea') {
    return `<g transform="${transform}" ${common}>
      <path d="M-70 -18 C-45 -42 -20 -42 5 -18 C30 6 52 6 74 -18"/>
      <path d="M-70 17 C-45 -7 -20 -7 5 17 C30 41 52 41 74 17"/>
      <path d="M-52 49 C-31 31 -10 31 11 49 C32 67 49 67 66 49"/>
    </g>`;
  }
  if (type === 'nature') {
    return `<g transform="${transform}" ${common}>
      <path d="M-74 58 L-22 -30 L4 8 L29 -47 L78 58 Z"/>
      <path d="M-38 -3 L-22 -30 L-7 -8 M14 -20 L29 -47 L47 -17"/>
      <path d="M-79 58 H82"/>
    </g>`;
  }
  if (type === 'city') {
    return `<g transform="${transform}" ${common}>
      <path d="M-66 58 V-12 H-20 V58 M-10 58 V-55 H36 V58 M46 58 V10 H74 V58"/>
      <path d="M-50 7 H-38 M-50 29 H-38 M5 -30 H20 M5 -6 H20 M5 18 H20 M58 30 H64"/>
      <path d="M-78 58 H84"/>
    </g>`;
  }
  return `<g transform="${transform}" ${common}>
    <path d="M-66 -15 C-51 -64 51 -64 66 -15 C38 -27 -38 -27 -66 -15 Z"/>
    <path d="M-50 -15 L-13 28 M50 -15 L13 28 M0 -24 V22"/>
    <circle cx="0" cy="37" r="10"/><path d="M0 47 V72 M0 54 L-18 67 M0 54 L18 67"/>
  </g>`;
}

function pageNumber(index) {
  return `<text x="1014" y="1303" text-anchor="end" fill="#91a8ba" font-size="19" font-weight="600">${String(index).padStart(2, '0')} / 07</text>`;
}

async function buildCover(bg, brand) {
  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="coverShade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.42"/>
          <stop offset="0.48" stop-color="#031426" stop-opacity="0.10"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.92"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#coverShade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="362" y="206" width="356" height="50" rx="25" fill="#071d2e" fill-opacity="0.90" stroke="#20d6df" stroke-width="2"/>
        <text x="540" y="239" fill="#56e9e7" font-size="19" font-weight="700" letter-spacing="5">KENDİNİ KEŞFET</text>
        <text x="540" y="350" fill="#ffffff" font-size="69" font-weight="800">SEYAHAT</text>
        <text x="540" y="429" fill="#ffffff" font-size="69" font-weight="800">KARAKTERİN</text>
        <text x="540" y="508" fill="#55e8e6" font-size="69" font-weight="800">HANGİSİ?</text>

        <circle cx="180" cy="710" r="91" fill="#091d2e" fill-opacity="0.90" stroke="#f7c64f" stroke-width="3"/>
        <circle cx="360" cy="785" r="91" fill="#091d2e" fill-opacity="0.90" stroke="#38bdf8" stroke-width="3"/>
        <circle cx="540" cy="710" r="91" fill="#091d2e" fill-opacity="0.90" stroke="#34d399" stroke-width="3"/>
        <circle cx="720" cy="785" r="91" fill="#091d2e" fill-opacity="0.90" stroke="#a78bfa" stroke-width="3"/>
        <circle cx="900" cy="710" r="91" fill="#091d2e" fill-opacity="0.90" stroke="#fb7a38" stroke-width="3"/>
        ${categoryIcon('history', 180, 710, '#f7c64f', 0.62)}
        ${categoryIcon('sea', 360, 785, '#38bdf8', 0.62)}
        ${categoryIcon('nature', 540, 710, '#34d399', 0.62)}
        ${categoryIcon('city', 720, 785, '#a78bfa', 0.62)}
        ${categoryIcon('adventure', 900, 710, '#fb7a38', 0.62)}

        <text x="540" y="1000" fill="#ffffff" font-size="34" font-weight="700">Kaydır, kendini bul.</text>
        <text x="540" y="1052" fill="#bfd0df" font-size="25">Son slaytta emojini yorumlara bırak.</text>
        <rect x="122" y="1136" width="836" height="105" rx="48" fill="#061a2b" fill-opacity="0.95" stroke="#1bcfdd" stroke-width="2"/>
        <text x="540" y="1200" fill="#ffffff" font-size="28" font-weight="700">5 karakter • 5 farklı keşif biçimi</text>
        ${pageNumber(1)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 350, top: 58 },
    ])
    .png()
    .toFile(path.join(outputDir, '01-seyahat-karakterin-hangisi.png'));
}

const slides = [
  {
    index: 2,
    slug: 'tarih-kasifi',
    type: 'history',
    color: '#f7c64f',
    background: 'aurora-history.jpg',
    screenshot: '02-place-detail.png',
    label: 'GEÇMİŞİN İZİNDE',
    title: ['TARİH', 'KAŞİFİ'],
    subtitle: ['Antik kentlerin, müzelerin ve', 'yüzyıllık hikâyelerin peşindesin.'],
    chips: ['MÜZELER', 'ANTİK KENTLER', 'HİKÂYELER'],
  },
  {
    index: 3,
    slug: 'sahil-gezgini',
    type: 'sea',
    color: '#38bdf8',
    background: 'aurora-sea.jpg',
    screenshot: '01-discover-map.png',
    label: 'MAVİYE DOĞRU',
    title: ['SAHİL', 'GEZGİNİ'],
    subtitle: ['Koylar, plajlar ve gün batımı', 'rotaları seni çağırıyor.'],
    chips: ['KOYLAR', 'PLAJLAR', 'GÜN BATIMI'],
  },
  {
    index: 4,
    slug: 'doga-tutkunu',
    type: 'nature',
    color: '#34d399',
    background: 'aurora-nature.jpg',
    screenshot: '03-smart-routes.png',
    label: 'ŞEHRİN ÖTESİNDE',
    title: ['DOĞA', 'TUTKUNU'],
    subtitle: ['Dağlarda, vadilerde ve yürüyüş', 'parkurlarında nefes alıyorsun.'],
    chips: ['VADİLER', 'YÜRÜYÜŞ', 'MANZARA'],
  },
  {
    index: 5,
    slug: 'sehir-meraklisi',
    type: 'city',
    color: '#a78bfa',
    background: 'aurora-city.jpg',
    screenshot: '04-route-map.png',
    label: 'SOKAK SOKAK',
    title: ['ŞEHİR', 'MERAKLISI'],
    subtitle: ['Sokakların ritmini, kültürü ve', 'yerel keşifleri seviyorsun.'],
    chips: ['SOKAKLAR', 'KÜLTÜR', 'YEREL KEŞİF'],
  },
  {
    index: 6,
    slug: 'macera-pesinde',
    type: 'adventure',
    color: '#fb7a38',
    background: 'aurora-nature-3.jpg',
    screenshot: '05-trip-plan.png',
    label: 'SINIRLARIN ÖTESİNDE',
    title: ['MACERA', 'PEŞİNDE'],
    subtitle: ['Yeni deneyimler, cesur rotalar ve', 'biraz adrenalin tam sana göre.'],
    chips: ['DENEYİM', 'ADRENALİN', 'YENİ ROTALAR'],
  },
];

function chipsMarkup(chips, color) {
  let x = 66;
  return chips
    .map((chip) => {
      const chipWidth = Math.max(132, 64 + chip.length * 11);
      const markup = `<rect x="${x}" y="911" width="${chipWidth}" height="48" rx="24" fill="#071d2e" fill-opacity="0.90" stroke="${color}" stroke-opacity="0.78"/>
        <text x="${x + chipWidth / 2}" y="942" text-anchor="middle" fill="#ffffff" font-size="16" font-weight="700" letter-spacing="1.2">${chip}</text>`;
      x += chipWidth + 13;
      return markup;
    })
    .join('\n');
}

async function buildCategorySlide(bg, brand, slide) {
  const screen = await roundedScreenshot(slide.screenshot);
  const screenShadow = await screenshotShadow(screen);
  const title = slide.title
    .map((line, index) => `<text x="66" y="${575 + index * 72}" fill="${index === 1 ? slide.color : '#ffffff'}" font-size="64" font-weight="800">${line}</text>`)
    .join('\n');
  const subtitle = slide.subtitle
    .map((line, index) => `<text x="68" y="${760 + index * 38}" fill="#c4d4e1" font-size="27" font-weight="400">${line}</text>`)
    .join('\n');

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="leftShade" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="#020d19" stop-opacity="0.97"/>
          <stop offset="0.58" stop-color="#031426" stop-opacity="0.80"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.30"/>
        </linearGradient>
        <linearGradient id="bottomShade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0.56" stop-color="#020d19" stop-opacity="0"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.93"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#leftShade)"/>
      <rect width="${width}" height="${height}" fill="url(#bottomShade)"/>
      <rect x="598" y="221" width="442" height="1000" rx="58" fill="#061a2b" fill-opacity="0.44" stroke="${slide.color}" stroke-opacity="0.70" stroke-width="3"/>
      <g font-family="Arial, Helvetica, sans-serif">
        <rect x="66" y="235" width="316" height="48" rx="24" fill="#071d2e" fill-opacity="0.94" stroke="${slide.color}" stroke-width="2"/>
        <text x="224" y="267" text-anchor="middle" fill="${slide.color}" font-size="17" font-weight="700" letter-spacing="3">${slide.label}</text>
        <circle cx="148" cy="401" r="96" fill="#071d2e" fill-opacity="0.92" stroke="${slide.color}" stroke-width="3"/>
        ${categoryIcon(slide.type, 148, 401, slide.color, 0.70)}
        ${title}
        ${subtitle}
        ${chipsMarkup(slide.chips, slide.color)}
        <rect x="66" y="1050" width="455" height="111" rx="42" fill="#061a2b" fill-opacity="0.94" stroke="${slide.color}" stroke-opacity="0.76" stroke-width="2"/>
        <text x="293" y="1093" text-anchor="middle" fill="${slide.color}" font-size="18" font-weight="700" letter-spacing="3">SANA UYUYOR MU?</text>
        <text x="293" y="1133" text-anchor="middle" fill="#ffffff" font-size="24" font-weight="700">Emojini son slayta taşı</text>
        ${pageNumber(slide.index)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 66, top: 55 },
      { input: screenShadow, left: 642, top: 274, opacity: 0.60 },
      { input: screen, left: 625, top: 250 },
    ])
    .png()
    .toFile(
      path.join(
        outputDir,
        `${String(slide.index).padStart(2, '0')}-${slide.slug}.png`,
      ),
    );
}

async function buildClosing(bg, brand) {
  const cards = [
    ['history', '#f7c64f', 'TARİH KAŞİFİ', 74, 477],
    ['sea', '#38bdf8', 'SAHİL GEZGİNİ', 557, 477],
    ['nature', '#34d399', 'DOĞA TUTKUNU', 74, 652],
    ['city', '#a78bfa', 'ŞEHİR MERAKLISI', 557, 652],
    ['adventure', '#fb7a38', 'MACERA PEŞİNDE', 315, 827],
  ];
  const cardsMarkup = cards
    .map(([type, color, label, x, y]) => `<g>
      <rect x="${x}" y="${y}" width="449" height="145" rx="38" fill="#061a2b" fill-opacity="0.94" stroke="${color}" stroke-width="2"/>
      <circle cx="${x + 75}" cy="${y + 72}" r="48" fill="#0b2335" stroke="${color}" stroke-opacity="0.75"/>
      ${categoryIcon(type, x + 75, y + 72, color, 0.30)}
      <text x="${x + 144}" y="${y + 64}" text-anchor="start" fill="#ffffff" font-size="23" font-weight="800">${label}</text>
      <text x="${x + 144}" y="${y + 101}" text-anchor="start" fill="${color}" font-size="20" font-weight="700">Yorumlara bırak</text>
    </g>`)
    .join('\n');

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.48"/>
          <stop offset="0.48" stop-color="#031426" stop-opacity="0.22"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.94"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="358" y="200" width="364" height="50" rx="25" fill="#071d2e" fill-opacity="0.90" stroke="#20d6df" stroke-width="2"/>
        <text x="540" y="233" fill="#55e8e6" font-size="18" font-weight="700" letter-spacing="5">ŞİMDİ SIRA SENDE</text>
        <text x="540" y="335" fill="#ffffff" font-size="62" font-weight="800">HANGİ GEZGİNSİN?</text>
        <text x="540" y="390" fill="#bfd0df" font-size="27">Sana en yakın karakterin emojisini seç.</text>
        ${cardsMarkup}
        <rect x="122" y="1052" width="836" height="128" rx="48" fill="#061a2b" fill-opacity="0.96" stroke="#1bcfdd" stroke-width="3"/>
        <text x="540" y="1100" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="4">YORUMLARDA BULUŞALIM</text>
        <text x="540" y="1147" fill="#ffffff" font-size="30" font-weight="800">Yalnızca emojini bırak ↓</text>
        <text x="540" y="1248" fill="#ffffff" font-size="25" font-weight="700">Wanderlust • Çok yakında</text>
        ${pageNumber(7)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 350, top: 58 },
    ])
    .png()
    .toFile(path.join(outputDir, '07-yorumlara-emojini-birak.png'));
}

async function main() {
  await fs.promises.mkdir(outputDir, { recursive: true });
  const brand = await logo(380);
  const coverBg = await background(revealBackground, 'centre');
  await buildCover(coverBg, brand);
  for (const slide of slides) {
    const bg = await background(path.join(achievementDir, slide.background));
    await buildCategorySlide(bg, brand, slide);
  }
  await buildClosing(coverBg, brand);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
