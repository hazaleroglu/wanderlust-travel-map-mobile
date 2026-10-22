const path = require('path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const outDir = path.join(root, 'store_assets/social/instagram');
const sourceDir = path.join(outDir, 'sources');
const width = 1080;
const height = 1350;

const logoPath = path.join(
  root,
  'assets/branding/wanderlust-stacked-wordmark-white-v4.png',
);
const framePath = path.join(
  root,
  'store_assets/mockups/iphone-18-pro-max-magenta-screen.png',
);
const screenshotPath = path.join(
  root,
  'store_assets/app_store/iphone_6_9/tr/01-discover-map.png',
);

function svgBuffer(markup) {
  return Buffer.from(markup);
}

async function background(file) {
  return sharp(path.join(sourceDir, file))
    .resize(width, height, { fit: 'cover', position: 'centre' })
    .png()
    .toBuffer();
}

async function logo(targetWidth) {
  return sharp(logoPath).resize({ width: targetWidth }).png().toBuffer();
}

async function buildPhone(screenPath = screenshotPath) {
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
  const screenMask = svgBuffer(`
    <svg width="${screenWidth}" height="${screenHeight}" xmlns="http://www.w3.org/2000/svg">
      <rect width="${screenWidth}" height="${screenHeight}" rx="86" fill="white"/>
    </svg>
  `);
  const screen = await sharp(screenPath)
    .resize(screenWidth, screenHeight, { fit: 'cover' })
    .composite([{ input: screenMask, blend: 'dest-in' }])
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
  const phone = await buildPhone(path.join(sourceDir, screenFile));
  let image = sharp(phone).resize({ width: targetWidth });
  if (rotation !== 0) {
    image = image.rotate(rotation, {
      background: { r: 0, g: 0, b: 0, alpha: 0 },
    });
  }
  return image.png().toBuffer();
}

async function buildTeaser() {
  const bg = await background('aurora-teaser-bg.png');
  const brand = await logo(520);
  const shading = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#02101f" stop-opacity="0.12"/>
          <stop offset="0.45" stop-color="#02101f" stop-opacity="0.48"/>
          <stop offset="1" stop-color="#02101f" stop-opacity="0.78"/>
        </linearGradient>
        <filter id="shadow" x="-30%" y="-30%" width="160%" height="160%">
          <feGaussianBlur in="SourceAlpha" stdDeviation="12"/>
          <feOffset dy="8"/>
          <feComponentTransfer><feFuncA type="linear" slope="0.65"/></feComponentTransfer>
          <feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge>
        </filter>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="326" y="395" width="428" height="58" rx="29" fill="#071d2e" fill-opacity="0.78" stroke="#20d6df" stroke-opacity="0.7"/>
        <text x="540" y="433" fill="#4be6e5" font-size="22" font-weight="700" letter-spacing="5">YENİ BİR KEŞİF DENEYİMİ</text>
        <text x="540" y="590" fill="#ffffff" font-size="84" font-weight="800" filter="url(#shadow)">YENİ BİR YOLCULUK</text>
        <text x="540" y="688" fill="#ffffff" font-size="84" font-weight="800" filter="url(#shadow)">BAŞLIYOR</text>
        <text x="540" y="774" fill="#b8c7d8" font-size="34" font-weight="400">Keşfetmeye hazır mısın?</text>
        <line x1="430" y1="865" x2="650" y2="865" stroke="#12cadb" stroke-width="3" stroke-linecap="round"/>
        <circle cx="540" cy="865" r="9" fill="#12cadb"/>
        <text x="540" y="1095" fill="#ffffff" font-size="30" font-weight="700" letter-spacing="9">ÇOK YAKINDA</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: shading, left: 0, top: 0 },
      { input: brand, left: 280, top: 105 },
    ])
    .png()
    .toFile(path.join(outDir, '01-before-reel-teaser.png'));
}

async function buildReveal() {
  const bg = await background('aurora-reveal-bg.png');
  const brand = await logo(420);
  const phone = await buildPhone();
  const resizedPhone = await sharp(phone).resize({ width: 455 }).png().toBuffer();
  const shadow = await sharp(resizedPhone)
    .tint('#000000')
    .blur(22)
    .png()
    .toBuffer();
  const overlay = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="leftShade" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="#031426" stop-opacity="0.78"/>
          <stop offset="0.52" stop-color="#031426" stop-opacity="0.32"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.08"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="#02101f" fill-opacity="0.12"/>
      <rect width="700" height="${height}" fill="url(#leftShade)"/>
      <g font-family="Arial, Helvetica, sans-serif">
        <rect x="64" y="282" width="242" height="52" rx="26" fill="#0b2638" fill-opacity="0.9" stroke="#20d6df" stroke-opacity="0.72"/>
        <text x="185" y="316" fill="#49e3e4" font-size="21" font-weight="700" text-anchor="middle" letter-spacing="4">WANDERLUST</text>
        <text x="64" y="448" fill="#ffffff" font-size="78" font-weight="800">KEŞFET.</text>
        <text x="64" y="535" fill="#ffffff" font-size="78" font-weight="800">PLANLA.</text>
        <text x="64" y="622" fill="#ffffff" font-size="78" font-weight="800">HATIRLA.</text>
        <text x="67" y="696" fill="#b8c7d8" font-size="29">Tek uygulama, sayısız rota.</text>
        <rect x="58" y="784" width="470" height="176" rx="34" fill="#061a2b" fill-opacity="0.9" stroke="#18cddd" stroke-opacity="0.72" stroke-width="2"/>
        <circle cx="104" cy="835" r="8" fill="#12cadb"/>
        <text x="128" y="846" fill="#55e8e6" font-size="24" font-weight="700" letter-spacing="5">ÇOK YAKINDA</text>
        <text x="93" y="905" fill="#ffffff" font-size="28" font-weight="700">App Store ve Google Play’de</text>
        <text x="64" y="1236" fill="#dce6ef" font-size="24" font-weight="600" letter-spacing="2">DÜNYAYI KEŞFET, ANILARINI BİRİKTİR.</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: overlay, left: 0, top: 0 },
      { input: brand, left: 64, top: 66 },
      { input: shadow, left: 602, top: 205, opacity: 0.44 },
      { input: resizedPhone, left: 585, top: 178 },
    ])
    .png()
    .toFile(path.join(outDir, '02-after-reel-announcement.png'));
}

async function buildComingSoonPromo() {
  const bg = await background('aurora-teaser-bg.png');
  const brand = await logo(440);
  const phone = await sizedPhone('onboarding-real.png', 410);
  const phoneShadow = await sharp(phone)
    .tint('#000000')
    .blur(24)
    .png()
    .toBuffer();
  const artwork = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.28"/>
          <stop offset="0.60" stop-color="#031426" stop-opacity="0.08"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.80"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">
        <rect x="360" y="258" width="360" height="54" rx="27" fill="#061c2d" fill-opacity="0.90" stroke="#22d3df" stroke-width="2"/>
        <text x="540" y="294" fill="#55e8e6" font-size="23" font-weight="700" letter-spacing="6">ÇOK YAKINDA</text>
        <text x="540" y="382" fill="#ffffff" font-size="58" font-weight="800">YENİ SEYAHAT ARKADAŞIN</text>
        <rect x="145" y="1168" width="790" height="116" rx="42" fill="#061a2b" fill-opacity="0.94" stroke="#1bcfdd" stroke-width="2"/>
        <text x="540" y="1220" fill="#55e8e6" font-size="22" font-weight="700" letter-spacing="4">WANDERLUST TRAVEL GUIDE</text>
        <text x="540" y="1262" fill="#ffffff" font-size="28" font-weight="700">App Store ve Google Play’de</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: artwork, left: 0, top: 0 },
      { input: brand, left: 320, top: 58 },
      { input: phoneShadow, left: 350, top: 425, opacity: 0.48 },
      { input: phone, left: 335, top: 400 },
    ])
    .png()
    .toFile(path.join(outDir, '03-coming-soon-with-real-screen.png'));
}

async function buildScreensShowcase() {
  const bg = await background('aurora-reveal-bg.png');
  const brand = await logo(350);
  const leftPhone = await sizedPhone('routes-real.png', 335, -7);
  const centrePhone = await sizedPhone('discover-real.png', 405);
  const rightPhone = await sizedPhone('collection-real.png', 335, 7);
  const centreShadow = await sharp(centrePhone)
    .tint('#000000')
    .blur(24)
    .png()
    .toBuffer();
  const artwork = svgBuffer(`
    <svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#031426" stop-opacity="0.42"/>
          <stop offset="0.48" stop-color="#031426" stop-opacity="0.10"/>
          <stop offset="1" stop-color="#031426" stop-opacity="0.68"/>
        </linearGradient>
      </defs>
      <rect width="${width}" height="${height}" fill="url(#shade)"/>
      <g font-family="Arial, Helvetica, sans-serif">
        <text x="66" y="253" fill="#ffffff" font-size="62" font-weight="800">HER YOLCULUK</text>
        <text x="66" y="323" fill="#ffffff" font-size="62" font-weight="800">TEK UYGULAMADA</text>
        <text x="68" y="372" fill="#b8c7d8" font-size="27">Keşfet, rotanı oluştur ve anılarını biriktir.</text>
        <rect x="100" y="1214" width="880" height="80" rx="40" fill="#09c7dc"/>
        <text x="540" y="1265" fill="#031426" font-size="25" font-weight="800" text-anchor="middle" letter-spacing="3">KEŞFET  •  PLANLA  •  HATIRLA</text>
      </g>
    </svg>
  `);

  await sharp(bg)
    .composite([
      { input: artwork, left: 0, top: 0 },
      { input: brand, left: 66, top: 52 },
      { input: leftPhone, left: 12, top: 520 },
      { input: rightPhone, left: 733, top: 520 },
      { input: centreShadow, left: 353, top: 438, opacity: 0.52 },
      { input: centrePhone, left: 338, top: 414 },
    ])
    .png()
    .toFile(path.join(outDir, '04-real-screens-feature-showcase.png'));
}

Promise.all([
  buildTeaser(),
  buildReveal(),
  buildComingSoonPromo(),
  buildScreensShowcase(),
]).catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
