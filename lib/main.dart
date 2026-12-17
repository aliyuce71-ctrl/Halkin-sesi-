<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover" />
  <meta name="theme-color" content="#004d34" />
  <meta name="apple-mobile-web-app-capable" content="yes" />
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
  <title>Halkın Sesi • Mobil Bildirim</title>
  <style>
    :root {
      --hs-dark: #004d34;
      --hs-light-bg: #e9f7f1;
      --hs-border: #b8dfcf;
      --hs-text: #1c2e26;
      --hs-muted: #526e62;
      --hs-white: #ffffff;
      --hs-ok: #0a7b4f;
      --safe-bottom: env(safe-area-inset-bottom, 12px);
    }

    * {
      box-sizing: border-box;
      -webkit-tap-highlight-color: transparent;
    }

    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #f2f6f4;
      color: var(--hs-text);
      margin: 0;
      padding: 0 0 calc(90px + var(--safe-bottom)) 0;
    }

    /* Sabit Üst Uygulama Barı */
    .app-header {
      position: sticky;
      top: 0;
      z-index: 20;
      background: var(--hs-dark);
      color: var(--hs-white);
      padding: 14px 16px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.12);
    }

    .app-header h1 {
      margin: 0;
      font-size: 1.08rem;
      font-weight: 700;
    }

    .app-header small {
      display: block;
      font-size: 0.74rem;
      opacity: 0.9;
      font-weight: 400;
    }

    .kvkk-strip {
      background: #d8f3e7;
      color: var(--hs-dark);
      font-size: 0.76rem;
      font-weight: 600;
      text-align: center;
      padding: 7px 12px;
      border-bottom: 1px solid var(--hs-border);
    }

    .container {
      max-width: 640px;
      margin: 0 auto;
      padding: 14px;
      display: flex;
      flex-direction: column;
      gap: 14px;
    }

    .card {
      background: var(--hs-white);
      border: 1px solid var(--hs-border);
      border-radius: 14px;
      padding: 14px;
    }

    .field-label {
      display: block;
      font-weight: 700;
      font-size: 0.88rem;
      margin-bottom: 6px;
    }

    /* 16px font iOS'ta otomatik zoom'u engeller */
    select, textarea {
      width: 100%;
      border: 1px solid var(--hs-border);
      border-radius: 10px;
      padding: 12px;
      font-size: 16px;
      color: var(--hs-text);
      background: #fff;
      appearance: none;
    }

    textarea {
      min-height: 100px;
      resize: vertical;
    }

    .spacer {
      height: 12px;
    }

    /* Büyük Dokunmatik Kamera & GPS Butonları */
    .media-actions {
      display: grid;
      grid-template-columns: 1fr;
      gap: 10px;
    }

    .btn {
      width: 100%;
      min-height: 48px;
      border: 1px solid var(--hs-dark);
      border-radius: 12px;
      padding: 12px 16px;
      font-size: 0.96rem;
      font-weight: 700;
      cursor: pointer;
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      transition: transform 0.08s ease, opacity 0.15s ease;
    }

    .btn:active {
      transform: scale(0.98);
    }

    .btn-primary {
      background: var(--hs-dark);
      color: #fff;
    }

    .btn-secondary {
      background: #fff;
      color: var(--hs-dark);
    }

    .btn-row-2 {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px;
    }

    .btn:disabled {
      opacity: 0.45;
      cursor: not-allowed;
    }

    .hint {
      font-size: 0.8rem;
      color: var(--hs-muted);
      margin: 8px 0 0;
      line-height: 1.4;
    }

    .badge-ok {
      display: inline-block;
      margin-top: 8px;
      background: #d2f4e5;
      color: var(--hs-ok);
      font-size: 0.8rem;
      font-weight: 700;
      padding: 5px 10px;
      border-radius: 999px;
    }

    #previewImg {
      width: 100%;
      max-height: 260px;
      border-radius: 10px;
      border: 1px solid var(--hs-border);
      margin-top: 10px;
      object-fit: cover;
      display: none;
    }

    /* Açılır Topluluk Kuralları (mobilde yer tasarrufu) */
    details.rules-box {
      background: #f8fbf9;
      border: 1px solid var(--hs-border);
      border-radius: 12px;
      padding: 12px 14px;
      font-size: 0.84rem;
      line-height: 1.45;
    }

    details.rules-box summary {
      font-weight: 700;
      cursor: pointer;
      color: var(--hs-dark);
    }

    details.rules-box ul {
      margin: 8px 0 0 18px;
      padding: 0;
    }

    .consent-label {
      display: flex;
      gap: 12px;
      align-items: flex-start;
      font-size: 0.85rem;
      line-height: 1.4;
      background: var(--hs-light-bg);
      padding: 12px;
      border-radius: 12px;
      border: 1px solid var(--hs-border);
      cursor: pointer;
    }

    .consent-label input {
      width: 22px;
      height: 22px;
      margin-top: 2px;
      flex-shrink: 0;
      accent-color: var(--hs-dark);
    }

    /* Sabit Alt Gönderim Barı */
    .bottom-bar {
      position: fixed;
      left: 0;
      right: 0;
      bottom: 0;
      z-index: 25;
      background: rgba(255, 255, 255, 0.96);
      backdrop-filter: blur(8px);
      border-top: 1px solid var(--hs-border);
      padding: 10px 14px calc(10px + var(--safe-bottom)) 14px;
    }

    .bottom-bar-inner {
      max-width: 640px;
      margin: 0 auto;
    }

    .toast {
      display: none;
      background: #d2f4e5;
      color: var(--hs-dark);
      border: 1px solid var(--hs-ok);
      padding: 12px 14px;
      border-radius: 12px;
      font-size: 0.88rem;
      font-weight: 600;
      line-height: 1.4;
    }
  </style>
</head>
<body>

  <header class="app-header">
    <div>
      <h1>Halkın Sesi • Bildir</h1>
      <small>Yönetici onayından sonra yayınlanır</small>
    </div>
  </header>
  <div class="kvkk-strip">
    Yüz, plaka, telefon ve isimler KVKK kapsamında gizlenir.
  </div>

  <form id="reportForm" class="container">
    <div class="card">
      <label class="field-label" for="institution">İlgili Kurum</label>
      <select id="institution" required>
        <option value="">Kurum seçiniz...</option>
        <option value="Arnavutköy Belediyesi">Arnavutköy Belediyesi</option>
        <option value="BEDAŞ">BEDAŞ</option>
        <option value="İSKİ">İSKİ</option>
        <option value="İGDAŞ">İGDAŞ</option>
        <option value="İBB">İstanbul Büyükşehir Belediyesi</option>
      </select>

      <div class="spacer"></div>

      <label class="field-label" for="category">Kategori</label>
      <select id="category" required>
        <option value="">Kategori seçiniz...</option>
        <option value="Altyapı">Altyapı</option>
        <option value="Aydınlatma">Aydınlatma</option>
        <option value="Çevre / Temizlik">Çevre / Temizlik</option>
        <option value="Ulaşım / Yol">Ulaşım / Yol</option>
        <option value="Su / Kanalizasyon">Su / Kanalizasyon</option>
      </select>

      <div class="spacer"></div>

      <label class="field-label" for="description">Sorun Açıklaması</label>
      <textarea id="description" maxlength="500" required
        placeholder="Sorunu net ve saygılı bir dille yazın (hakaret ve kişisel veri eklemeyin)."></textarea>
    </div>

    <!-- Anlık Kamera & GPS -->
    <div class="card">
      <label class="field-label">Kanıt ve Konum Doğrulama</label>
      <div class="media-actions">
        <button type="button" class="btn btn-primary" id="btnCamera">
          Anlık Fotoğraf Çek (Önerilen)
        </button>
        <div class="btn-row-2">
          <button type="button" class="btn btn-secondary" id="btnGallery">
            Galeriden Seç
          </button>
          <button type="button" class="btn btn-secondary" id="btnGps">
            GPS Konum Al
          </button>
        </div>
      </div>

      <input type="file" id="cameraInput" accept="image/*" capture="environment" hidden />
      <input type="file" id="galleryInput" accept="image/*" hidden />

      <p class="hint" id="mediaHint">
        Anlık çekilen ve GPS konumu eşleşen bildirimler yönetici incelemesinde öncelik alır.
      </p>
      <div id="gpsStatus"></div>
      <img id="previewImg" alt="Fotoğraf önizlemesi" />
    </div>

    <!-- Kurallar (mobilde dokunarak açılır) -->
    <details class="rules-box">
      <summary>Topluluk Kuralları ve Yayın İlkeleri (Görüntüle)</summary>
      <ul>
        <li><strong>Yönetici Onayı:</strong> Her bildirim yayınlanmadan önce yönetici kontrolünden geçer.</li>
        <li><strong>Gerçeklik ve Güncellik:</strong> Eski veya manipüle edilmiş görseller reddedilir.</li>
        <li><strong>KVKK ve Gizlilik:</strong> Yüz, plaka, telefon ve özel konut içi veriler gizlenir veya reddedilir.</li>
        <li><strong>Uygunsuz İçerik Yasağı:</strong> Küfür, hakaret, tehdit, müstehcenlik, aşırı şiddet, reklam ve spam yasaktır.</li>
      </ul>
    </details>

    <!-- Zorunlu Hukuki Sorumluluk Kutusu -->
    <label class="consent-label">
      <input type="checkbox" id="legalConsent" required />
      <span>
        Paylaştığım bilgi, konum ve görsellerin gerçek ve güncel olduğunu; içeriğin doğruluğundan ve doğabilecek her türlü hukuki sorumluluktan bizzat sorumlu olduğumu, Topluluk Kuralları ve KVKK metnini kabul ettiğimi beyan ederim.
      </span>
    </label>

    <div class="toast" id="successToast">
      Bildiriminiz alındı ve yönetici onayına gönderildi. Kontrolden geçtikten sonra akışta ve haritada yayınlanacaktır.
    </div>

    <!-- Alt Sabit Gönder Butonu -->
    <div class="bottom-bar">
      <div class="bottom-bar-inner">
        <button type="submit" class="btn btn-primary" id="submitBtn" disabled>
          Bildirimi Gönder (Onaya İlet)
        </button>
      </div>
    </div>
  </form>

  <script>
    const btnCamera = document.getElementById('btnCamera');
    const btnGallery = document.getElementById('btnGallery');
    const btnGps = document.getElementById('btnGps');
    const cameraInput = document.getElementById('cameraInput');
    const galleryInput = document.getElementById('galleryInput');
    const previewImg = document.getElementById('previewImg');
    const mediaHint = document.getElementById('mediaHint');
    const gpsStatus = document.getElementById('gpsStatus');
    const legalConsent = document.getElementById('legalConsent');
    const submitBtn = document.getElementById('submitBtn');
    const reportForm = document.getElementById('reportForm');
    const successToast = document.getElementById('successToast');

    let imageSource = null;
    let coords = null;

    btnCamera.addEventListener('click', () => cameraInput.click());
    btnGallery.addEventListener('click', () => galleryInput.click());

    function handleFile(file, sourceType) {
      if (!file) return;
      imageSource = sourceType;
      const reader = new FileReader();
      reader.onload = (e) => {
        previewImg.src = e.target.result;
        previewImg.style.display = 'block';
      };
      reader.readAsDataURL(file);

      mediaHint.textContent =
        sourceType === 'camera'
          ? 'Anlık kamera görüntüsü eklendi (öncelikli inceleme).'
          : 'Galeriden görsel seçildi. Eski veya manipüle edilmiş görseller yönetici onayından geçemez.';
    }

    cameraInput.addEventListener('change', (e) => handleFile(e.target.files[0], 'camera'));
    galleryInput.addEventListener('change', (e) => handleFile(e.target.files[0], 'gallery'));

    btnGps.addEventListener('click', () => {
      if (!navigator.geolocation) {
        gpsStatus.innerHTML = '<span class="hint">Tarayıcınız konum özelliğini desteklemiyor.</span>';
        return;
      }
      gpsStatus.innerHTML = '<span class="hint">GPS konumu alınıyor...</span>';
      navigator.geolocation.getCurrentPosition(
        (pos) => {
          coords = {
            lat: pos.coords.latitude.toFixed(5),
            lng: pos.coords.longitude.toFixed(5),
          };
          gpsStatus.innerHTML = `<span class="badge-ok">Konum Eşleşti • ${coords.lat}, ${coords.lng}</span>`;
        },
        () => {
          gpsStatus.innerHTML = '<span class="hint">Konum izni verilemedi. Telefon ayarlarından konum iznini açın.</span>';
        },
        { enableHighAccuracy: true, timeout: 8000 }
      );
    });

    legalConsent.addEventListener('change', () => {
      submitBtn.disabled = !legalConsent.checked;
    });

    reportForm.addEventListener('submit', (e) => {
      e.preventDefault();
      if (!legalConsent.checked) return;

      successToast.style.display = 'block';
      successToast.scrollIntoView({ behavior: 'smooth', block: 'center' });
      reportForm.reset();
      previewImg.style.display = 'none';
      gpsStatus.innerHTML = '';
      submitBtn.disabled = true;
      imageSource = null;
      coords = null;
    });
  </script>
</body>
</html>
