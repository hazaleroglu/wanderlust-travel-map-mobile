const fs = require('fs');
const path = require('path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const outputDir = path.join(
  root,
  'store_assets/social/instagram/smart-day-planner-v1',
);
const backgroundPath = path.join(
  root,
  'store_assets/social/instagram/sources/aurora-route-planner-v1.png',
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
    .modulate({ brightness: 0.82, saturation: 1.08 })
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
      <rect width="${screenWidth}" height="${screenHeight}" rx="86" fill="#fff"/>
    </svg>
  `);
  const screenPath = path.isAbsolute(screenFile)
    ? screenFile
    : path.join(screenshotDir, screenFile);
  const screen = await sharp(screenPath)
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

async function shadowFor(image, blur = 26) {
  return sharp(image).tint('#000814').blur(blur).png().toBuffer();
}

function pageNumber(index) {
  return `<text x="1014" y="1303" text-anchor="end" fill="#91a8ba" font-size="19" font-weight="600">${String(index).padStart(2, '0')} / 07</text>`;
}

function titleLines(lines, x, startY, size = 56, lineHeight = 66) {
  return lines
    .map(
      (line, index) =>
        `<text x="${x}" y="${startY + index * lineHeight}" fill="${index === lines.length - 1 ? '#55e8e6' : '#ffffff'}" font-size="${size}" font-weight="800">${line}</text>`,
    )
    .join('\n');
}

function bodyLines(lines, x, startY) {
  return lines
    .map(
      (line, index) =>
        `<text x="${x}" y="${startY + index * 38}" fill="#bfd0df" font-size="27">${line}</text>`,
    )
    .join('\n');
}

async function buildCover(bg, brand) {
  const leftPhone = await sizedPhone('03-smart-routes.png', 310, -7);
  const centrePhone = await sizedPhone('04-route-map.png', 390);
  const rightPhone = await sizedPhone('06-smart-packing.png', 310, 7);
  const centreShadow = await shadowFor(centrePhone);

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.30"/>
          <stop offset="0.56" stop-color="#031426" stop-opacity="0.10"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.92"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="382" y="198" width="316" height="50" rx="25" fill="#061a2b" fill-opacity="0.94" stroke="#20d6df" stroke-width="2"/>
        <text x="540" y="231" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="5">5 ADIMDA PLANLA</text>
        <text x="540" y="322" fill="#ffffff" font-size="60" font-weight="800">YENİ BİR ŞEHİRDE</text>
        <text x="540" y="393" fill="#ffffff" font-size="60" font-weight="800">1 GÜNÜNÜ NASIL</text>
        <text x="540" y="464" fill="#55e8e6" font-size="60" font-weight="800">PLANLARSIN?</text>
        <rect x="120" y="1160" width="840" height="110" rx="48" fill="#061a2b" fill-opacity="0.96" stroke="#1bcfdd" stroke-width="2"/>
        <text x="540" y="1207" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="4">KONUMDAN ROTAYA</text>
        <text x="540" y="1249" fill="#ffffff" font-size="28" font-weight="700">Kaydır, günü birlikte planlayalım</text>
        ${pageNumber(1)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 350, top: 55 },
      { input: leftPhone, left: 4, top: 610 },
      { input: rightPhone, left: 765, top: 610 },
      { input: centreShadow, left: 346, top: 510, opacity: 0.55 },
      { input: centrePhone, left: 330, top: 490 },
    ])
    .png()
    .toFile(path.join(outputDir, '01-yeni-sehirde-bir-gun.png'));
}

const slides = [
  {
    index: 2,
    slug: 'baslangic-noktani-sec',
    file: path.join(
      root,
      'store_assets/social/instagram/sources/start-map-picker-ios.png',
    ),
    step: '1. ADIM',
    title: ['BAŞLANGIÇ', 'NOKTANI SEÇ'],
    body: ['Konumunu kullan veya', 'haritada istediğin noktadan', 'keşfe başla.'],
    note: 'Nereden başlayacağına sen karar ver.',
  },
  {
    index: 3,
    slug: 'sana-ozel-rotani-olustur',
    file: '03-smart-routes.png',
    step: '2. ADIM',
    title: ['SANA ÖZEL', 'ROTANI OLUŞTUR'],
    body: ['Wanderlust; yakınlık, süre', 've ilgi alanlarına göre', 'rota önerileri hazırlasın.'],
    note: 'Her gün, bulunduğun yere göre planlanır.',
  },
  {
    index: 4,
    slug: 'duraklarini-haritada-gor',
    file: '04-route-map.png',
    step: '3. ADIM',
    title: ['DURAKLARINI', 'HARİTADA GÖR'],
    body: ['Güzergâhı, durak sırasını', 've günün tamamını tek', 'haritada incele.'],
    note: 'Rotan hazır olduğunda navigasyonda aç.',
  },
  {
    index: 5,
    slug: 'planini-kisisellestir',
    file: '05-trip-plan.png',
    step: '4. ADIM',
    title: ['PLANINI', 'KİŞİSELLEŞTİR'],
    body: ['Durak ekle, çıkar, sırala', 've her gezi gününü kendi', 'ritmine göre düzenle.'],
    note: 'Plan değişirse rotan da sana uyum sağlar.',
  },
  {
    index: 6,
    slug: 'rotana-gore-hazirlan',
    file: '06-smart-packing.png',
    step: '5. ADIM',
    title: ['ROTANA GÖRE', 'HAZIRLAN'],
    body: ['Akıllı Bavul, planındaki', 'duraklara göre kişisel bir', 'kontrol listesi oluştursun.'],
    note: 'Eksiksiz hazırlan, keşfe odaklan.',
  },
];

async function buildFeatureSlide(bg, brand, slide) {
  const phone = await sizedPhone(slide.file, 510, 2);
  const phoneShadow = await shadowFor(phone);
  const title = titleLines(slide.title, 68, 390);
  const body = bodyLines(slide.body, 70, 570);

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="leftShade" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="#031426" stop-opacity="0.94"/>
          <stop offset="0.58" stop-color="#031426" stop-opacity="0.67"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.12"/>
        </linearGradient>
        <linearGradient id="bottomShade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0.58" stop-color="#031426" stop-opacity="0"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.76"/>
        </linearGradient>
      </defs>
      <rect width="690" height="${height}" fill="url(#leftShade)"/>
      <rect width="${width}" height="${height}" fill="url(#bottomShade)"/>
      <g font-family="Arial, Helvetica, sans-serif">
        <rect x="48" y="250" width="510" height="700" rx="44" fill="#061a2b" fill-opacity="0.70" stroke="#1bcfdd" stroke-opacity="0.45"/>
        <rect x="68" y="292" width="230" height="50" rx="25" fill="#0a2738" stroke="#20d6df" stroke-width="2"/>
        <circle cx="95" cy="317" r="14" fill="#1bd7df"/>
        <text x="124" y="324" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="4">${slide.step}</text>
        ${title}
        ${body}
        <line x1="70" y1="724" x2="330" y2="724" stroke="#1bd7df" stroke-width="4" stroke-linecap="round"/>
        <circle cx="70" cy="724" r="8" fill="#1bd7df"/>
        <rect x="68" y="776" width="440" height="112" rx="32" fill="#071d2e" fill-opacity="0.96" stroke="#20d6df" stroke-opacity="0.72"/>
        <text x="96" y="823" fill="#55e8e6" font-size="18" font-weight="700" letter-spacing="2">GEZGİN İPUCU</text>
        <text x="96" y="860" fill="#ffffff" font-size="20" font-weight="600">${slide.note}</text>
        ${pageNumber(slide.index)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 66, top: 57 },
      { input: phoneShadow, left: 558, top: 286, opacity: 0.58 },
      { input: phone, left: 540, top: 264 },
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
  const leftPhone = await sizedPhone('03-smart-routes.png', 340, -7);
  const centrePhone = await sizedPhone('04-route-map.png', 405);
  const rightPhone = await sizedPhone('06-smart-packing.png', 340, 7);
  const centreShadow = await shadowFor(centrePhone);

  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.35"/>
          <stop offset="0.52" stop-color="#031426" stop-opacity="0.12"/>
          <stop offset="1" stop-color="#020d19" stop-opacity="0.94"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <text x="540" y="282" fill="#ffffff" font-size="59" font-weight="800">SEN ŞEHRİ SEÇ.</text>
        <text x="540" y="352" fill="#55e8e6" font-size="59" font-weight="800">WANDERLUST PLANLASIN.</text>
        <text x="540" y="405" fill="#bfd0df" font-size="27">İlk hangi şehir için rota oluşturmak isterdin?</text>
        <rect x="120" y="1082" width="840" height="160" rx="50" fill="#061a2b" fill-opacity="0.97" stroke="#1bcfdd" stroke-width="3"/>
        <text x="540" y="1136" fill="#55e8e6" font-size="19" font-weight="700" letter-spacing="5">YORUMLARA YAZ</text>
        <text x="540" y="1183" fill="#ffffff" font-size="31" font-weight="800">Wanderlust • Çok yakında</text>
        <text x="540" y="1218" fill="#bfd0df" font-size="22">iOS ve Android’de</text>
        ${pageNumber(7)}
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 350, top: 55 },
      { input: leftPhone, left: 3, top: 515 },
      { input: rightPhone, left: 738, top: 515 },
      { input: centreShadow, left: 341, top: 460, opacity: 0.58 },
      { input: centrePhone, left: 324, top: 438 },
    ])
    .png()
    .toFile(path.join(outputDir, '07-wanderlust-planlasin.png'));
}

async function main() {
  await fs.promises.mkdir(outputDir, { recursive: true });
  const bg = await background();
  const brand = await logo(380);
  await buildCover(bg, brand);
  for (const slide of slides) {
    await buildFeatureSlide(bg, brand, slide);
  }
  await buildClosing(bg, brand);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
