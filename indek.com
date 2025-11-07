<!doctype html>
<html lang="id">
 <head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Toko Diamond Game</title>
  <script src="/_sdk/data_sdk.js"></script>
  <script src="/_sdk/element_sdk.js"></script>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    body {
      box-sizing: border-box;
      margin: 0;
      padding: 0;
      font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
    }
    
    * {
      box-sizing: border-box;
    }

    .game-card {
      transition: transform 0.2s, box-shadow 0.2s;
    }

    .game-card:hover {
      transform: translateY(-4px);
      box-shadow: 0 8px 16px rgba(0,0,0,0.1);
    }

    .package-item {
      transition: all 0.2s;
      cursor: pointer;
    }

    .package-item:hover {
      transform: scale(1.02);
    }

    .package-item.selected {
      border-width: 2px;
    }

    .payment-method {
      transition: all 0.2s;
      cursor: pointer;
    }

    .payment-method:hover {
      transform: scale(1.02);
    }

    .payment-method.selected {
      border-width: 2px;
    }

    .btn-primary {
      transition: all 0.2s;
    }

    .btn-primary:hover:not(:disabled) {
      transform: translateY(-2px);
      box-shadow: 0 4px 12px rgba(0,0,0,0.15);
    }

    .btn-primary:disabled {
      opacity: 0.5;
      cursor: not-allowed;
    }

    .modal {
      display: none;
      position: fixed;
      top: 0;
      left: 0;
      width: 100%;
      height: 100%;
      background: rgba(0,0,0,0.5);
      z-index: 1000;
      align-items: center;
      justify-content: center;
    }

    .modal.active {
      display: flex;
    }

    .toast {
      position: fixed;
      top: 20px;
      right: 20px;
      padding: 16px 24px;
      border-radius: 8px;
      color: white;
      font-weight: 500;
      z-index: 2000;
      animation: slideIn 0.3s ease;
    }

    @keyframes slideIn {
      from {
        transform: translateX(400px);
        opacity: 0;
      }
      to {
        transform: translateX(0);
        opacity: 1;
      }
    }

    .loading-spinner {
      border: 3px solid rgba(255,255,255,0.3);
      border-top: 3px solid white;
      border-radius: 50%;
      width: 20px;
      height: 20px;
      animation: spin 0.8s linear infinite;
      display: inline-block;
      margin-right: 8px;
    }

    @keyframes spin {
      0% { transform: rotate(0deg); }
      100% { transform: rotate(360deg); }
    }
  </style>
  <style>@view-transition { navigation: auto; }</style>
 </head>
 <body>
  <div id="app"></div>
  <script>
    const defaultConfig = {
      background_color: "#0f172a",
      card_color: "#1e293b",
      primary_color: "#3b82f6",
      text_color: "#f1f5f9",
      accent_color: "#10b981",
      font_family: "Inter",
      font_size: 16,
      store_title: "DiamondStore",
      store_tagline: "Top Up Game Tercepat & Terpercaya",
      whatsapp_number: "628123456789"
    };

    let config = { ...defaultConfig };
    let currentStep = 'game';
    let selectedGame = null;
    let selectedPackage = null;
    let selectedPayment = null;
    let userId = '';
    let isSubmitting = false;

    const games = [
      { id: 'ml', name: 'Mobile Legends', icon: '⚔️', userIdLabel: 'User ID & Zone ID' },
      { id: 'ff', name: 'Free Fire', icon: '🔥', userIdLabel: 'User ID' },
      { id: 'pubg', name: 'PUBG Mobile', icon: '🎮', userIdLabel: 'Player ID' },
      { id: 'genshin', name: 'Genshin Impact', icon: '⭐', userIdLabel: 'UID & Server' },
      { id: 'cod', name: 'Call of Duty', icon: '🎯', userIdLabel: 'Player ID' },
      { id: 'valorant', name: 'Valorant', icon: '💎', userIdLabel: 'Riot ID' }
    ];

    const packages = {
      ml: [
        { diamonds: 86, price: 20000, bonus: '+6 Bonus' },
        { diamonds: 172, price: 40000, bonus: '+12 Bonus' },
        { diamonds: 257, price: 60000, bonus: '+18 Bonus' },
        { diamonds: 344, price: 80000, bonus: '+24 Bonus' },
        { diamonds: 429, price: 100000, bonus: '+30 Bonus' },
        { diamonds: 878, price: 200000, bonus: '+62 Bonus' }
      ],
      ff: [
        { diamonds: 70, price: 10000, bonus: '' },
        { diamonds: 140, price: 20000, bonus: '' },
        { diamonds: 355, price: 50000, bonus: '' },
        { diamonds: 720, price: 100000, bonus: '' },
        { diamonds: 1450, price: 200000, bonus: '' },
        { diamonds: 2180, price: 300000, bonus: '' }
      ],
      pubg: [
        { diamonds: 60, price: 15000, bonus: '' },
        { diamonds: 325, price: 75000, bonus: '' },
        { diamonds: 660, price: 150000, bonus: '' },
        { diamonds: 1800, price: 400000, bonus: '' },
        { diamonds: 3850, price: 850000, bonus: '' },
        { diamonds: 8100, price: 1700000, bonus: '' }
      ],
      genshin: [
        { diamonds: 60, price: 16000, bonus: 'Genesis' },
        { diamonds: 330, price: 79000, bonus: 'Genesis' },
        { diamonds: 1090, price: 249000, bonus: 'Genesis' },
        { diamonds: 2240, price: 479000, bonus: 'Genesis' },
        { diamonds: 3880, price: 799000, bonus: 'Genesis' },
        { diamonds: 8080, price: 1599000, bonus: 'Genesis' }
      ],
      cod: [
        { diamonds: 26, price: 5000, bonus: 'CP' },
        { diamonds: 53, price: 10000, bonus: 'CP' },
        { diamonds: 132, price: 25000, bonus: 'CP' },
        { diamonds: 264, price: 50000, bonus: 'CP' },
        { diamonds: 528, price: 100000, bonus: 'CP' },
        { diamonds: 1056, price: 200000, bonus: 'CP' }
      ],
      valorant: [
        { diamonds: 125, price: 15000, bonus: 'VP' },
        { diamonds: 420, price: 50000, bonus: 'VP' },
        { diamonds: 700, price: 80000, bonus: 'VP' },
        { diamonds: 1375, price: 150000, bonus: 'VP' },
        { diamonds: 2400, price: 250000, bonus: 'VP' },
        { diamonds: 5350, price: 550000, bonus: 'VP' }
      ]
    };

    const paymentMethods = [
      { id: 'dana', name: 'DANA', icon: '💳' },
      { id: 'qris', name: 'QRIS', icon: '📱' },
      { id: 'indomaret', name: 'Indomaret', icon: '🏪' },
      { id: 'gopay', name: 'GoPay', icon: '💚' }
    ];

    function formatPrice(price) {
      return new Intl.NumberFormat('id-ID', {
        style: 'currency',
        currency: 'IDR',
        minimumFractionDigits: 0
      }).format(price);
    }

    function showToast(message, type = 'success') {
      const toast = document.createElement('div');
      toast.className = 'toast';
      toast.style.background = type === 'success' ? config.accent_color : '#ef4444';
      toast.textContent = message;
      document.body.appendChild(toast);
      setTimeout(() => toast.remove(), 3000);
    }

    function selectGame(game) {
      selectedGame = game;
      selectedPackage = null;
      selectedPayment = null;
      userId = '';
      currentStep = 'userId';
      render();
    }

    function selectPackage(pkg) {
      selectedPackage = pkg;
      currentStep = 'payment';
      render();
    }

    function selectPayment(payment) {
      selectedPayment = payment;
      render();
    }

    function goBack() {
      if (currentStep === 'userId') {
        currentStep = 'game';
        selectedGame = null;
      } else if (currentStep === 'payment') {
        currentStep = 'userId';
        selectedPackage = null;
      }
      render();
    }

    async function submitOrder() {
      if (!userId.trim()) {
        showToast('Mohon isi User ID', 'error');
        return;
      }

      if (!selectedPackage || !selectedPayment) {
        showToast('Mohon pilih paket dan metode pembayaran', 'error');
        return;
      }

      isSubmitting = true;
      render();

      const orderId = 'ORD' + Date.now();
      const orderData = {
        order_id: orderId,
        game: selectedGame.name,
        user_id: userId,
        package: `${selectedPackage.diamonds} Diamond`,
        price: selectedPackage.price,
        payment_method: selectedPayment.name,
        timestamp: new Date().toISOString()
      };

      const result = await window.dataSdk.create(orderData);

      isSubmitting = false;

      if (result.isOk) {
        const whatsappUrl = `https://wa.me/${config.whatsapp_number}?text=${encodeURIComponent(
          `Halo, saya ingin order:\n\n` +
          `Order ID: ${orderId}\n` +
          `Game: ${selectedGame.name}\n` +
          `User ID: ${userId}\n` +
          `Paket: ${selectedPackage.diamonds} Diamond\n` +
          `Harga: ${formatPrice(selectedPackage.price)}\n` +
          `Pembayaran: ${selectedPayment.name}`
        )}`;
        
        window.open(whatsappUrl, '_blank', 'noopener,noreferrer');
        showToast('Pesanan berhasil! Mengarahkan ke WhatsApp...');
        
        setTimeout(() => {
          selectedGame = null;
          selectedPackage = null;
          selectedPayment = null;
          userId = '';
          currentStep = 'game';
          render();
        }, 2000);
      } else {
        showToast('Gagal membuat pesanan. Silakan coba lagi.', 'error');
        render();
      }
    }

    function render() {
      const customFont = config.font_family || defaultConfig.font_family;
      const baseFontStack = '-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif';
      const baseSize = config.font_size || defaultConfig.font_size;

      document.body.style.background = config.background_color || defaultConfig.background_color;
      document.body.style.fontFamily = `${customFont}, ${baseFontStack}`;
      document.body.style.fontSize = `${baseSize}px`;

      let content = '';

      if (currentStep === 'game') {
        content = `
          <div style="min-height: 100%; padding: 24px; background: ${config.background_color};">
            <div style="max-width: 1200px; margin: 0 auto;">
              <div style="text-align: center; margin-bottom: 48px;">
                <h1 style="font-size: ${baseSize * 2.5}px; font-weight: 800; color: ${config.text_color}; margin: 0 0 12px 0;">
                  ${config.store_title}
                </h1>
                <p style="font-size: ${baseSize * 1.125}px; color: ${config.text_color}; opacity: 0.8; margin: 0;">
                  ${config.store_tagline}
                </p>
              </div>

              <div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 20px;">
                ${games.map(game => `
                  <div class="game-card" onclick="selectGame(${JSON.stringify(game).replace(/"/g, '&quot;')})" 
                       style="background: ${config.card_color}; border-radius: 16px; padding: 24px; cursor: pointer; border: 2px solid transparent;">
                    <div style="font-size: ${baseSize * 3}px; text-align: center; margin-bottom: 16px;">
                      ${game.icon}
                    </div>
                    <h3 style="font-size: ${baseSize * 1.25}px; font-weight: 700; color: ${config.text_color}; text-align: center; margin: 0;">
                      ${game.name}
                    </h3>
                  </div>
                `).join('')}
              </div>
            </div>
          </div>
        `;
      } else if (currentStep === 'userId') {
        content = `
          <div style="min-height: 100%; padding: 24px; background: ${config.background_color};">
            <div style="max-width: 800px; margin: 0 auto;">
              <button onclick="goBack()" style="background: ${config.card_color}; color: ${config.text_color}; border: none; padding: 12px 24px; border-radius: 8px; font-size: ${baseSize}px; cursor: pointer; margin-bottom: 24px; font-weight: 600;">
                ← Kembali
              </button>

              <div style="background: ${config.card_color}; border-radius: 16px; padding: 32px; margin-bottom: 24px;">
                <div style="text-align: center; margin-bottom: 24px;">
                  <div style="font-size: ${baseSize * 3}px; margin-bottom: 12px;">${selectedGame.icon}</div>
                  <h2 style="font-size: ${baseSize * 1.75}px; font-weight: 700; color: ${config.text_color}; margin: 0;">
                    ${selectedGame.name}
                  </h2>
                </div>

                <div style="margin-bottom: 24px;">
                  <label for="userId" style="display: block; font-size: ${baseSize}px; font-weight: 600; color: ${config.text_color}; margin-bottom: 8px;">
                    ${selectedGame.userIdLabel}
                  </label>
                  <input 
                    type="text" 
                    id="userId" 
                    value="${userId}"
                    oninput="userId = this.value"
                    placeholder="Masukkan ${selectedGame.userIdLabel}"
                    style="width: 100%; padding: 14px; border-radius: 8px; border: 2px solid ${config.primary_color}; background: ${config.background_color}; color: ${config.text_color}; font-size: ${baseSize}px;"
                  />
                </div>
              </div>

              <div style="background: ${config.card_color}; border-radius: 16px; padding: 32px;">
                <h3 style="font-size: ${baseSize * 1.5}px; font-weight: 700; color: ${config.text_color}; margin: 0 0 20px 0;">
                  Pilih Paket Diamond
                </h3>
                <div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(200px, 1fr)); gap: 16px;">
                  ${packages[selectedGame.id].map(pkg => `
                    <div class="package-item ${selectedPackage?.diamonds === pkg.diamonds ? 'selected' : ''}" 
                         onclick="selectPackage(${JSON.stringify(pkg).replace(/"/g, '&quot;')})"
                         style="background: ${config.background_color}; border: 2px solid ${selectedPackage?.diamonds === pkg.diamonds ? config.primary_color : 'transparent'}; border-radius: 12px; padding: 20px; text-align: center;">
                      <div style="font-size: ${baseSize * 1.5}px; font-weight: 700; color: ${config.primary_color}; margin-bottom: 4px;">
                        ${pkg.diamonds} 💎
                      </div>
                      ${pkg.bonus ? `<div style="font-size: ${baseSize * 0.875}px; color: ${config.accent_color}; margin-bottom: 8px;">${pkg.bonus}</div>` : ''}
                      <div style="font-size: ${baseSize * 1.125}px; font-weight: 600; color: ${config.text_color};">
                        ${formatPrice(pkg.price)}
                      </div>
                    </div>
                  `).join('')}
                </div>
              </div>
            </div>
          </div>
        `;
      } else if (currentStep === 'payment') {
        content = `
          <div style="min-height: 100%; padding: 24px; background: ${config.background_color};">
            <div style="max-width: 800px; margin: 0 auto;">
              <button onclick="goBack()" style="background: ${config.card_color}; color: ${config.text_color}; border: none; padding: 12px 24px; border-radius: 8px; font-size: ${baseSize}px; cursor: pointer; margin-bottom: 24px; font-weight: 600;">
                ← Kembali
              </button>

              <div style="background: ${config.card_color}; border-radius: 16px; padding: 32px; margin-bottom: 24px;">
                <h3 style="font-size: ${baseSize * 1.5}px; font-weight: 700; color: ${config.text_color}; margin: 0 0 20px 0;">
                  Ringkasan Pesanan
                </h3>
                <div style="display: flex; justify-content: space-between; margin-bottom: 12px;">
                  <span style="color: ${config.text_color}; opacity: 0.8; font-size: ${baseSize}px;">Game</span>
                  <span style="color: ${config.text_color}; font-weight: 600; font-size: ${baseSize}px;">${selectedGame.name}</span>
                </div>
                <div style="display: flex; justify-content: space-between; margin-bottom: 12px;">
                  <span style="color: ${config.text_color}; opacity: 0.8; font-size: ${baseSize}px;">User ID</span>
                  <span style="color: ${config.text_color}; font-weight: 600; font-size: ${baseSize}px;">${userId}</span>
                </div>
                <div style="display: flex; justify-content: space-between; margin-bottom: 12px;">
                  <span style="color: ${config.text_color}; opacity: 0.8; font-size: ${baseSize}px;">Paket</span>
                  <span style="color: ${config.text_color}; font-weight: 600; font-size: ${baseSize}px;">${selectedPackage.diamonds} Diamond</span>
                </div>
                <div style="border-top: 1px solid ${config.text_color}33; margin: 16px 0; padding-top: 16px;">
                  <div style="display: flex; justify-content: space-between;">
                    <span style="color: ${config.text_color}; font-weight: 700; font-size: ${baseSize * 1.25}px;">Total</span>
                    <span style="color: ${config.primary_color}; font-weight: 700; font-size: ${baseSize * 1.25}px;">${formatPrice(selectedPackage.price)}</span>
                  </div>
                </div>
              </div>

              <div style="background: ${config.card_color}; border-radius: 16px; padding: 32px; margin-bottom: 24px;">
                <h3 style="font-size: ${baseSize * 1.5}px; font-weight: 700; color: ${config.text_color}; margin: 0 0 20px 0;">
                  Pilih Metode Pembayaran
                </h3>
                <div style="display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 16px;">
                  ${paymentMethods.map(payment => `
                    <div class="payment-method ${selectedPayment?.id === payment.id ? 'selected' : ''}"
                         onclick="selectPayment(${JSON.stringify(payment).replace(/"/g, '&quot;')})"
                         style="background: ${config.background_color}; border: 2px solid ${selectedPayment?.id === payment.id ? config.primary_color : 'transparent'}; border-radius: 12px; padding: 20px; text-align: center;">
                      <div style="font-size: ${baseSize * 2}px; margin-bottom: 8px;">${payment.icon}</div>
                      <div style="font-size: ${baseSize}px; font-weight: 600; color: ${config.text_color};">
                        ${payment.name}
                      </div>
                    </div>
                  `).join('')}
                </div>
              </div>

              <button 
                onclick="submitOrder()" 
                ${!selectedPayment || isSubmitting ? 'disabled' : ''}
                class="btn-primary"
                style="width: 100%; background: ${config.primary_color}; color: white; border: none; padding: 18px; border-radius: 12px; font-size: ${baseSize * 1.125}px; font-weight: 700; cursor: pointer;">
                ${isSubmitting ? '<span class="loading-spinner"></span>Memproses...' : 'Beli Sekarang'}
              </button>
            </div>
          </div>
        `;
      }

      document.getElementById('app').innerHTML = content;
    }

    async function onConfigChange(newConfig) {
      config = { ...config, ...newConfig };
      render();
    }

    const dataHandler = {
      onDataChanged(data) {
        // Data disimpan ke Canva Sheet, tidak perlu ditampilkan di UI
      }
    };

    async function init() {
      if (window.dataSdk) {
        const initResult = await window.dataSdk.init(dataHandler);
        if (!initResult.isOk) {
          console.error("Failed to initialize data SDK");
        }
      }

      if (window.elementSdk) {
        window.elementSdk.init({
          defaultConfig,
          onConfigChange,
          mapToCapabilities: (config) => ({
            recolorables: [
              {
                get: () => config.background_color || defaultConfig.background_color,
                set: (value) => {
                  config.background_color = value;
                  window.elementSdk.setConfig({ background_color: value });
                }
              },
              {
                get: () => config.card_color || defaultConfig.card_color,
                set: (value) => {
                  config.card_color = value;
                  window.elementSdk.setConfig({ card_color: value });
                }
              },
              {
                get: () => config.text_color || defaultConfig.text_color,
                set: (value) => {
                  config.text_color = value;
                  window.elementSdk.setConfig({ text_color: value });
                }
              },
              {
                get: () => config.primary_color || defaultConfig.primary_color,
                set: (value) => {
                  config.primary_color = value;
                  window.elementSdk.setConfig({ primary_color: value });
                }
              },
              {
                get: () => config.accent_color || defaultConfig.accent_color,
                set: (value) => {
                  config.accent_color = value;
                  window.elementSdk.setConfig({ accent_color: value });
                }
              }
            ],
            borderables: [],
            fontEditable: {
              get: () => config.font_family || defaultConfig.font_family,
              set: (value) => {
                config.font_family = value;
                window.elementSdk.setConfig({ font_family: value });
              }
            },
            fontSizeable: {
              get: () => config.font_size || defaultConfig.font_size,
              set: (value) => {
                config.font_size = value;
                window.elementSdk.setConfig({ font_size: value });
              }
            }
          }),
          mapToEditPanelValues: (config) => new Map([
            ["store_title", config.store_title || defaultConfig.store_title],
            ["store_tagline", config.store_tagline || defaultConfig.store_tagline],
            ["whatsapp_number", config.whatsapp_number || defaultConfig.whatsapp_number]
          ])
        });
      }

      render();
    }

    init();
  </script>
 <script>(function(){function c(){var b=a.contentDocument||a.contentWindow.document;if(b){var d=b.createElement('script');d.innerHTML="window.__CF$cv$params={r:'99a91ec224f46032',t:'MTc2MjQ3OTYwMS4wMDAwMDA='};var a=document.createElement('script');a.nonce='';a.src='/cdn-cgi/challenge-platform/scripts/jsd/main.js';document.getElementsByTagName('head')[0].appendChild(a);";b.getElementsByTagName('head')[0].appendChild(d)}}if(document.body){var a=document.createElement('iframe');a.height=1;a.width=1;a.style.position='absolute';a.style.top=0;a.style.left=0;a.style.border='none';a.style.visibility='hidden';document.body.appendChild(a);if('loading'!==document.readyState)c();else if(window.addEventListener)document.addEventListener('DOMContentLoaded',c);else{var e=document.onreadystatechange||function(){};document.onreadystatechange=function(b){e(b);'loading'!==document.readyState&&(document.onreadystatechange=e,c())}}}})();</script></body>
</html>
