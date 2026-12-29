// Menu labels (2026-12-25): clear names with
// icon + label + chevron rows, 16 languages.
// Language follows aurea.chat.language; ja fallback.
import Foundation

enum AureaMenuLabels {
    static let languages = ["ja", "en", "zh-cn", "zh-tw", "ko", "es", "fr", "de", "pt", "ru", "ar", "hi", "id", "vi", "th", "tr"]
    static let table: [String: [String]] = [
        "profile": ["プロフィール", "Profile", "个人资料", "個人資料", "프로필", "Perfil", "Profil", "Profil", "Perfil", "Профиль", "الملف الشخصي", "प्रोफ़ाइल", "Profil", "Hồ sơ", "โปรไฟล์", "Profil"],
        "place": ["位置情報", "Location", "位置信息", "位置資訊", "위치 정보", "Ubicación", "Localisation", "Standort", "Localização", "Местоположение", "الموقع", "स्थान", "Lokasi", "Vị trí", "ตำแหน่ง", "Konum"],
        "features": ["機能一覧", "All features", "功能列表", "功能列表", "기능 목록", "Funciones", "Fonctionnalités", "Funktionen", "Recursos", "Функции", "الميزات", "सुविधाएँ", "Fitur", "Tính năng", "ฟีเจอร์", "Özellikler"],
        "credits": ["クレジット・有料プラン（準備中）", "Credits & plans (coming soon)", "额度与付费方案（准备中）", "額度與付費方案（準備中）", "크레딧·유료 플랜 (준비 중)", "Créditos y planes (pronto)", "Crédits et offres (bientôt)", "Credits & Tarife (bald)", "Créditos e planos (em breve)", "Кредиты и тарифы (скоро)", "الرصيد والخطط (قريبًا)", "क्रेडिट और प्लान (जल्द)", "Kredit & paket (segera)", "Tín dụng & gói (sắp có)", "เครดิตและแพ็กเกจ (เร็ว ๆ นี้)", "Kredi ve planlar (yakında)"],
        "phoneDesk": ["電話（準備中）", "Phone (coming soon)", "电话（准备中）", "電話（準備中）", "전화 (준비 중)", "Teléfono (pronto)", "Téléphone (bientôt)", "Telefon (bald)", "Telefone (em breve)", "Телефон (скоро)", "الهاتف (قريبًا)", "फ़ोन (जल्द)", "Telepon (segera)", "Điện thoại (sắp có)", "โทรศัพท์ (เร็ว ๆ นี้)", "Telefon (yakında)"],
        "screenShare": ["画面共有を始める", "Start screen sharing", "开始屏幕共享", "開始螢幕共享", "화면 공유 시작", "Compartir pantalla", "Partager l'écran", "Bildschirm teilen", "Compartilhar tela", "Начать показ экрана", "بدء مشاركة الشاشة", "स्क्रीन शेयर शुरू करें", "Mulai berbagi layar", "Bắt đầu chia sẻ màn hình", "เริ่มแชร์หน้าจอ", "Ekran paylaşımını başlat"],
        "stopShare": ["画面共有を止める", "Stop screen sharing", "停止屏幕共享", "停止螢幕共享", "화면 공유 중지", "Detener pantalla compartida", "Arrêter le partage", "Teilen stoppen", "Parar compartilhamento", "Остановить показ экрана", "إيقاف مشاركة الشاشة", "स्क्रीन शेयर रोकें", "Hentikan berbagi layar", "Dừng chia sẻ màn hình", "หยุดแชร์หน้าจอ", "Paylaşımı durdur"],
        "history": ["操作履歴", "Activity history", "操作记录", "操作記錄", "작업 기록", "Historial", "Historique", "Verlauf", "Histórico", "История действий", "سجل النشاط", "गतिविधि इतिहास", "Riwayat aktivitas", "Lịch sử hoạt động", "ประวัติการใช้งาน", "Etkinlik geçmişi"],
        "setup": ["初期設定", "Setup", "初始设置", "初始設定", "초기 설정", "Configuración inicial", "Configuration initiale", "Einrichtung", "Configuração inicial", "Первоначальная настройка", "الإعداد الأولي", "प्रारंभिक सेटअप", "Pengaturan awal", "Thiết lập ban đầu", "ตั้งค่าเริ่มต้น", "İlk kurulum"],
        "detailsHistory": ["くわしい履歴", "Detailed history", "设置详情与记录", "設定詳情與記錄", "설정 상세와 기록", "Detalles de ajustes e historial", "Détails des réglages et historique", "Einstellungsdetails & Verlauf", "Detalhes de configurações e histórico", "Детали настроек и история", "تفاصيل الإعدادات والسجل", "सेटिंग विवरण और इतिहास", "Detail pengaturan & riwayat", "Chi tiết cài đặt & lịch sử", "รายละเอียดการตั้งค่าและประวัติ", "Ayar ayrıntıları ve geçmiş"],
        "approvalSafety": ["承認と安全", "Approvals & safety", "审批与安全", "審批與安全", "승인과 안전", "Aprobaciones y seguridad", "Approbations et sécurité", "Freigaben & Sicherheit", "Aprovações e segurança", "Подтверждения и безопасность", "الموافقات والأمان", "अनुमोदन और सुरक्षा", "Persetujuan & keamanan", "Phê duyệt & an toàn", "การอนุมัติและความปลอดภัย", "Onaylar ve güvenlik"],
        "inviteCode": ["招待コード", "Invite code", "邀请码", "邀請碼", "초대 코드", "Código de invitación", "Code d'invitation", "Einladungscode", "Código de convite", "Код приглашения", "رمز الدعوة", "आमंत्रण कोड", "Kode undangan", "Mã mời", "รหัสเชิญ", "Davet kodu"],
        "voiceMemo": ["音声メモ", "Voice memo", "语音备忘", "語音備忘", "음성 메모", "Nota de voz", "Mémo vocal", "Sprachnotiz", "Nota de voz", "Голосовая заметка", "مذكرة صوتية", "वॉइस मेमो", "Memo suara", "Ghi âm ghi chú", "บันทึกเสียง", "Sesli not"],
        "shared": ["共有メンバー", "Shared members", "共享空间", "共享空間", "공유 공간", "Espacio compartido", "Espace partagé", "Gemeinsamer Bereich", "Espaço compartilhado", "Общее пространство", "المساحة المشتركة", "साझा स्थान", "Ruang bersama", "Không gian chia sẻ", "พื้นที่แชร์ร่วมกัน", "Paylaşılan alan"],
        "phonePc": ["スマホとPCの連携（準備中）", "Phone & PC link (coming soon)", "手机与电脑联动（准备中）", "手機與電腦連動（準備中）", "휴대폰·PC 연동 (준비 중)", "Enlace móvil y PC (pronto)", "Lien mobile et PC (bientôt)", "Handy-PC-Verbindung (bald)", "Celular e PC (em breve)", "Связь телефона и ПК (скоро)", "ربط الهاتف والكمبيوتر (قريبًا)", "फ़ोन-PC लिंक (जल्द)", "Tautan ponsel & PC (segera)", "Liên kết điện thoại & PC (sắp có)", "เชื่อมมือถือกับ PC (เร็ว ๆ นี้)", "Telefon-PC bağlantısı (yakında)"],
        "connector": ["外部サービス連携", "Connected services", "外部服务连接", "外部服務連接", "외부 서비스 연결", "Servicios conectados", "Services connectés", "Verbundene Dienste", "Serviços conectados", "Подключённые сервисы", "الخدمات المتصلة", "जुड़ी सेवाएँ", "Layanan terhubung", "Dịch vụ đã kết nối", "บริการที่เชื่อมต่อ", "Bağlı hizmetler"],
        "today": ["今日のまとめ", "Today's summary", "今日摘要", "今日摘要", "오늘 요약", "Resumen de hoy", "Résumé du jour", "Tagesübersicht", "Resumo de hoje", "Итоги дня", "ملخص اليوم", "आज का सारांश", "Ringkasan hari ini", "Tóm tắt hôm nay", "สรุปวันนี้", "Bugünün özeti"],
        "approvals": ["承認待ち一覧", "Pending approvals", "待审批列表", "待審批列表", "승인 대기 목록", "Aprobaciones pendientes", "Approbations en attente", "Ausstehende Freigaben", "Aprovações pendentes", "Ожидающие подтверждения", "الموافقات المعلقة", "लंबित अनुमोदन", "Persetujuan tertunda", "Phê duyệt đang chờ", "รายการรออนุมัติ", "Bekleyen onaylar"],
        "services": ["AUREAサービス一覧", "AUREA services", "AUREA 服务列表", "AUREA 服務列表", "AUREA 서비스 목록", "Servicios de AUREA", "Services AUREA", "AUREA-Dienste", "Serviços AUREA", "Сервисы AUREA", "خدمات AUREA", "AUREA सेवाएँ", "Layanan AUREA", "Dịch vụ AUREA", "บริการ AUREA", "AUREA hizmetleri"],
        "help": ["ヘルプ", "Help", "帮助", "說明", "도움말", "Ayuda", "Aide", "Hilfe", "Ajuda", "Справка", "المساعدة", "सहायता", "Bantuan", "Trợ giúp", "ช่วยเหลือ", "Yardım"],
        "sellDesk": ["販売サポート（準備中）", "Sales support (coming soon)", "销售支持（准备中）", "銷售支援（準備中）", "판매 지원 (준비 중)", "Soporte de ventas (pronto)", "Assistance commerciale (bientôt)", "Verkaufsunterstützung (bald)", "Suporte de vendas (em breve)", "Поддержка продаж (скоро)", "دعم المبيعات (قريبًا)", "बिक्री सहायता (जल्द)", "Dukungan penjualan (segera)", "Hỗ trợ bán hàng (sắp có)", "การสนับสนุนการขาย (เร็ว ๆ นี้)", "Satış desteği (yakında)"],
        "schedule": ["予定とお願いごと（準備中）", "Schedule & delegated tasks (coming soon)", "日程与委托执行（准备中）", "日程與委託執行（準備中）", "일정과 맡긴 작업 (준비 중)", "Agenda y tareas delegadas (pronto)", "Agenda et tâches déléguées (bientôt)", "Termine & delegierte Aufgaben (bald)", "Agenda e tarefas delegadas (em breve)", "Расписание и порученные задачи (скоро)", "الجدول والمهام المفوضة (قريبًا)", "कार्यक्रम और सौंपे कार्य (जल्द)", "Jadwal & tugas yang didelegasikan (segera)", "Lịch trình & việc được giao (sắp có)", "ตารางงานและงานที่มอบหมาย (เร็ว ๆ นี้)", "Program ve devredilen görevler (yakında)"],
        "other": ["その他", "More", "更多", "更多", "기타", "Más", "Plus", "Mehr", "Mais", "Ещё", "المزيد", "अन्य", "Lainnya", "Thêm", "อื่น ๆ", "Diğer"],
        "autoLearn": ["自律学習（使うほど学ぶ）", "Autonomous learning", "自主学习", "自主學習", "자율 학습", "Aprendizaje autónomo", "Apprentissage autonome", "Autonomes Lernen", "Aprendizado autônomo", "Автономное обучение", "التعلم الذاتي", "स्वायत्त सीखना", "Pembelajaran otonom", "Học tự chủ", "การเรียนรู้อัตโนมัติ", "Özerk öğrenme"],
        "memory": ["記憶", "Memory", "记忆", "記憶", "기억", "Memoria", "Mémoire", "Gedächtnis", "Memória", "Память", "الذاكرة", "स्मृति", "Memori", "Bộ nhớ", "ความจำ", "Hafıza"],
        "pcApproval": ["PC作業の承認", "Approve PC work", "审批电脑操作", "審批電腦操作", "PC 작업 승인", "Aprobar trabajo en PC", "Approuver le travail PC", "PC-Arbeit freigeben", "Aprovar trabalho no PC", "Подтверждение работы ПК", "الموافقة على عمل الكمبيوتر", "PC कार्य अनुमोदन", "Setujui kerja PC", "Phê duyệt việc trên PC", "อนุมัติงาน PC", "PC işini onayla"],
        "settings": ["設定", "Settings", "设置", "設定", "설정", "Ajustes", "Réglages", "Einstellungen", "Configurações", "Настройки", "الإعدادات", "सेटिंग्स", "Pengaturan", "Cài đặt", "การตั้งค่า", "Ayarlar"],
        "emergencyStop": ["緊急停止", "Emergency stop", "紧急停止", "緊急停止", "긴급 정지", "Parada de emergencia", "Arrêt d'urgence", "Notstopp", "Parada de emergência", "Аварийная остановка", "إيقاف طارئ", "आपातकालीन रोक", "Berhenti darurat", "Dừng khẩn cấp", "หยุดฉุกเฉิน", "Acil durdurma"],
        "inbox": ["受信箱", "Inbox", "收件箱", "收件匣", "받은편지함", "Bandeja de entrada", "Boîte de réception", "Posteingang", "Caixa de entrada", "Входящие", "البريد الوارد", "इनबॉक्स", "Kotak masuk", "Hộp thư đến", "กล่องข้อความ", "Gelen kutusu"],
        "lineMessage": ["LINE連携メッセージ", "LINE linked messages", "LINE 联动消息", "LINE 連動訊息", "LINE 연동 메시지", "Mensajes vinculados a LINE", "Messages liés à LINE", "LINE-Nachrichten", "Mensagens vinculadas ao LINE", "Сообщения через LINE", "رسائل LINE المرتبطة", "LINE से जुड़े संदेश", "Pesan terhubung LINE", "Tin nhắn liên kết LINE", "ข้อความที่เชื่อมกับ LINE", "LINE bağlantılı mesajlar"],
        "chat": ["チャット", "Chat", "聊天", "聊天", "채팅", "Chat", "Discussion", "Chat", "Chat", "Чат", "المحادثة", "चैट", "Obrolan", "Trò chuyện", "แชท", "Sohbet"],
        "locationShare": ["位置情報の共有（準備中）", "Share location (coming soon)", "共享位置（准备中）", "共享位置（準備中）", "위치 공유 (준비 중)", "Compartir ubicación (pronto)", "Partager la position (bientôt)", "Standort teilen (bald)", "Compartilhar localização (em breve)", "Поделиться местоположением (скоро)", "مشاركة الموقع (قريبًا)", "स्थान साझा करें (जल्द)", "Bagikan lokasi (segera)", "Chia sẻ vị trí (sắp có)", "แชร์ตำแหน่ง (เร็ว ๆ นี้)", "Konum paylaş (yakında)"],
        "appStore": ["公式アプリと更新（準備中）", "Official apps & updates (coming soon)", "官方应用与更新（准备中）", "官方應用與更新（準備中）", "공식 앱과 업데이트 (준비 중)", "Apps oficiales y actualizaciones (pronto)", "Apps officielles et mises à jour (bientôt)", "Offizielle Apps & Updates (bald)", "Apps oficiais e atualizações (em breve)", "Официальные приложения и обновления (скоро)", "التطبيقات الرسمية والتحديثات (قريبًا)", "आधिकारिक ऐप और अपडेट (जल्द)", "Aplikasi resmi & pembaruan (segera)", "Ứng dụng chính thức & cập nhật (sắp có)", "แอปทางการและอัปเดต (เร็ว ๆ นี้)", "Resmi uygulamalar ve güncellemeler (yakında)"],
        "catFrequent": ["よく使う", "Frequently used", "常用", "常用", "자주 사용", "Frecuentes", "Fréquents", "Häufig", "Frequentes", "Частые", "المستخدمة كثيرًا", "अक्सर उपयोग", "Sering dipakai", "Thường dùng", "ใช้บ่อย", "Sık kullanılan"],
        "catEarn": ["報酬・クレジット", "Rewards & credits", "奖励与额度", "獎勵與額度", "보상·크레딧", "Recompensas y créditos", "Récompenses et crédits", "Belohnungen & Credits", "Recompensas e créditos", "Награды и кредиты", "المكافآت والرصيد", "पुरस्कार और क्रेडिट", "Hadiah & kredit", "Phần thưởng & tín dụng", "รางวัลและเครดิต", "Ödüller ve krediler"],
        "catAgent": ["AIエージェント", "AI agent", "AI 智能体", "AI 智能體", "AI 에이전트", "Agente de IA", "Agent IA", "KI-Agent", "Agente de IA", "ИИ-агент", "وكيل الذكاء الاصطناعي", "AI एजेंट", "Agen AI", "Tác nhân AI", "เอเจนต์ AI", "Yapay zekâ ajanı"],
        "catCommunity": ["コミュニティ", "Community", "社区", "社群", "커뮤니티", "Comunidad", "Communauté", "Community", "Comunidade", "Сообщество", "المجتمع", "समुदाय", "Komunitas", "Cộng đồng", "ชุมชน", "Topluluk"],
        "catUseful": ["便利機能", "Useful tools", "实用功能", "實用功能", "편리 기능", "Herramientas útiles", "Outils utiles", "Nützliche Funktionen", "Ferramentas úteis", "Полезные функции", "أدوات مفيدة", "उपयोगी सुविधाएँ", "Fitur berguna", "Tính năng hữu ích", "ฟีเจอร์ที่เป็นประโยชน์", "Kullanışlı araçlar"],
        "catSafety": ["安全", "Safety", "安全", "安全", "안전", "Seguridad", "Sécurité", "Sicherheit", "Segurança", "Безопасность", "الأمان", "सुरक्षा", "Keamanan", "An toàn", "ความปลอดภัย", "Güvenlik"],
        "menuSearch": ["メニューを検索", "Search the menu", "搜索菜单", "搜尋選單", "메뉴 검색", "Buscar en el menú", "Rechercher dans le menu", "Menü durchsuchen", "Pesquisar no menu", "Поиск по меню", "ابحث في القائمة", "मेनू खोजें", "Cari di menu", "Tìm trong menu", "ค้นหาในเมนู", "Menüde ara"],
        "preparing": ["準備中", "Coming soon", "准备中", "準備中", "준비 중", "Pronto", "Bientôt", "Bald", "Em breve", "Скоро", "قريبًا", "जल्द", "Segera", "Sắp có", "เร็ว ๆ นี้", "Yakında"],
        "noResults": ["見つかりませんでした", "No matches found", "没有找到", "沒有找到", "찾지 못했습니다", "Sin resultados", "Aucun résultat", "Keine Treffer", "Nenhum resultado", "Ничего не найдено", "لا توجد نتائج", "कोई परिणाम नहीं", "Tidak ditemukan", "Không tìm thấy", "ไม่พบรายการ", "Sonuç bulunamadı"],
        "talkCashback": ["話して貯まる", "Earn by talking", "聊天攒额度", "聊天累積額度", "대화로 크레딧 모으기", "Gana créditos hablando", "Gagner des crédits en parlant", "Credits durch Reden verdienen", "Ganhar créditos conversando", "Кредиты за разговор", "اكسب الرصيد بالمحادثة", "बात करके क्रेडिट कमाएँ", "Dapat kredit dari obrolan", "Kiếm tín dụng khi trò chuyện", "สะสมเครดิตจากการคุย", "Konuşarak kredi kazan"],
        "earnRoutes": ["自動で貯まる方法", "Ways to earn credits", "攒额度的方法", "累積額度的方法", "크레딧 모으는 방법", "Formas de ganar créditos", "Gagner des crédits", "Credits verdienen", "Formas de ganhar créditos", "Способы заработать кредиты", "طرق كسب الرصيد", "क्रेडिट कमाने के तरीके", "Cara mendapat kredit", "Cách kiếm tín dụng", "วิธีสะสมเครดิต", "Kredi kazanma yolları"],
        "affiliateAuto": ["自動で紹介報酬", "Automatic referral rewards", "推荐奖励与联盟", "推薦獎勵與聯盟", "소개 보상·제휴", "Referidos y afiliados", "Parrainage et affiliation", "Empfehlungen & Affiliate", "Indicações e afiliados", "Рефералы и партнёрство", "الإحالات والتسويق بالعمولة", "रेफ़रल और एफिलिएट", "Rujukan & afiliasi", "Giới thiệu & liên kết", "แนะนำเพื่อนและแอฟฟิลิเอต", "Davet ve satış ortaklığı"],
        "freeBenefits": ["無料特典", "Free benefits", "免费福利", "免費福利", "무료 혜택", "Beneficios gratuitos", "Avantages gratuits", "Kostenlose Vorteile", "Benefícios gratuitos", "Бесплатные бонусы", "مزايا مجانية", "मुफ़्त लाभ", "Manfaat gratis", "Ưu đãi miễn phí", "สิทธิประโยชน์ฟรี", "Ücretsiz avantajlar"],
        "copyRevenue": ["販売の分配", "Sales revenue share", "智能体复制收益分配", "智能體複製收益分配", "에이전트 복제 수익 분배", "Ingresos por copias del agente", "Revenus des copies d'agent", "Erlöse aus Agent-Kopien", "Receita de cópias do agente", "Доход от копий агента", "أرباح نسخ الوكيل", "एजेंट कॉपी आय", "Pendapatan salinan agen", "Doanh thu bản sao tác nhân", "รายได้จากการคัดลอกเอเจนต์", "Ajan kopyası geliri"],
        "gpuSharing": ["GPUの貸し借り", "GPU sharing", "GPU 共享", "GPU 共享", "GPU 대여·공유", "GPU compartida", "Partage de GPU", "GPU teilen", "Compartilhar GPU", "Обмен GPU", "مشاركة GPU", "GPU साझा करें", "Berbagi GPU", "Chia sẻ GPU", "แบ่งปัน GPU", "GPU paylaşımı"],
        "commandTower": ["まとめて指示", "Give instructions at once", "总览面板", "總覽面板", "전체 대시보드", "Panel general", "Tableau de bord général", "Übersicht", "Painel geral", "Общий обзор", "لوحة النظرة العامة", "समग्र डैशबोर्ड", "Dasbor ringkasan", "Bảng tổng quan", "แดชบอร์ดภาพรวม", "Genel bakış paneli"],
        "agentInbox": ["入力待ち・承認", "Waiting input & approvals", "待输入与审批", "待輸入與審批", "입력 대기·승인", "Entrada y aprobaciones pendientes", "Saisies et approbations en attente", "Ausstehende Eingaben & Freigaben", "Entradas e aprovações pendentes", "Ожидающие ввод и подтверждения", "الإدخال والموافقات المعلقة", "लंबित इनपुट और अनुमोदन", "Input & persetujuan tertunda", "Đầu vào & phê duyệt đang chờ", "รอการป้อนและอนุมัติ", "Bekleyen giriş ve onaylar"],
        "agentNotifications": ["通知一覧", "Notifications", "通知列表", "通知列表", "알림 목록", "Notificaciones", "Notifications", "Benachrichtigungen", "Notificações", "Уведомления", "الإشعارات", "सूचनाएँ", "Notifikasi", "Thông báo", "การแจ้งเตือน", "Bildirimler"],
        "cloudWindows": ["クラウドWindows", "Cloud Windows", "云端 Windows", "雲端 Windows", "클라우드 Windows", "Windows en la nube", "Windows cloud", "Cloud-Windows", "Windows na nuvem", "Облачная Windows", "Windows السحابية", "क्लाउड Windows", "Windows cloud", "Windows đám mây", "Windows บนคลาวด์", "Bulut Windows"],
        "agentFleet": ["エージェントごとのPC・ブラウザ（準備中）", "PCs & browsers per agent (coming soon)", "每个智能体的电脑与浏览器（准备中）", "每個代理的電腦與瀏覽器（準備中）", "에이전트별 PC·브라우저 (준비 중)", "PC y navegadores por agente (pronto)", "PC et navigateurs par agent (bientôt)", "PCs & Browser pro Agent (bald)", "PCs e navegadores por agente (em breve)", "ПК и браузеры каждого агента (скоро)", "أجهزة ومتصفحات كل وكيل (قريبًا)", "हर एजेंट के PC व ब्राउज़र (जल्द)", "PC & browser per agen (segera)", "PC & trình duyệt theo tác nhân (sắp có)", "PC และเบราว์เซอร์ของแต่ละเอเจนต์ (เร็ว ๆ นี้)", "Ajan başına PC ve tarayıcılar (yakında)"],
        "complexOps": ["難しいお願い", "Hard requests", "委托复杂任务", "委託複雜任務", "복잡한 작업 맡기기", "Delegar tareas complejas", "Déléguer des tâches complexes", "Komplexe Aufgaben delegieren", "Delegar tarefas complexas", "Поручить сложные задачи", "تفويض المهام المعقدة", "जटिल कार्य सौंपें", "Delegasikan tugas kompleks", "Giao việc phức tạp", "มอบหมายงานซับซ้อน", "Karmaşık görevleri devret"],
        "bulkAccount": ["アカウントをまとめて作成", "Create accounts together", "批量创建账号", "批量建立帳號", "계정 일괄 생성", "Creación masiva de cuentas", "Création de comptes en masse", "Konten massenhaft erstellen", "Criação de contas em massa", "Массовое создание аккаунтов", "إنشاء حسابات جماعي", "एक साथ खाते बनाएँ", "Buat akun massal", "Tạo tài khoản hàng loạt", "สร้างบัญชีจำนวนมาก", "Toplu hesap oluşturma"],
        "browserAi": ["ブラウザでAIを使う", "Use AI in the browser", "在浏览器中使用 AI", "在瀏覽器中使用 AI", "브라우저에서 AI 사용", "Usar IA en el navegador", "Utiliser l'IA dans le navigateur", "KI im Browser nutzen", "Usar IA no navegador", "ИИ в браузере", "استخدام الذكاء الاصطناعي في المتصفح", "ब्राउज़र में AI उपयोग करें", "Pakai AI di browser", "Dùng AI trên trình duyệt", "ใช้ AI ในเบราว์เซอร์", "Tarayıcıda yapay zekâ kullan"],
        "quickTalk": ["すぐ話す", "Talk now", "立即对话", "立即對話", "바로 말하기", "Hablar ahora", "Parler maintenant", "Sofort sprechen", "Falar agora", "Говорить сейчас", "تحدث الآن", "अभी बात करें", "Bicara sekarang", "Nói ngay", "พูดเลย", "Hemen konuş"],
        "workLog": ["作業履歴", "Work history", "作业记录", "作業記錄", "작업 기록", "Historial de trabajo", "Historique de travail", "Arbeitsverlauf", "Histórico de trabalho", "История работ", "سجل العمل", "कार्य इतिहास", "Riwayat kerja", "Lịch sử công việc", "ประวัติการทำงาน", "Çalışma geçmişi"],
        "friends": ["友達・メッセージ", "Friends & messages", "好友与消息", "好友與訊息", "친구·메시지", "Amigos y mensajes", "Amis et messages", "Freunde & Nachrichten", "Amigos e mensagens", "Друзья и сообщения", "الأصدقاء والرسائل", "दोस्त और संदेश", "Teman & pesan", "Bạn bè & tin nhắn", "เพื่อนและข้อความ", "Arkadaşlar ve mesajlar"],
        "openRooms": ["オープンチャット", "Open chat", "开放聊天", "開放聊天", "오픈 채팅", "Chat abierto", "Discussion ouverte", "Offener Chat", "Chat aberto", "Открытый чат", "الدردشة المفتوحة", "ओपन चैट", "Obrolan terbuka", "Trò chuyện mở", "แชทเปิด", "Açık sohbet"],
        "userIdSearch": ["ユーザーID検索", "Search by user ID", "按用户 ID 搜索", "以使用者 ID 搜尋", "사용자 ID 검색", "Buscar por ID de usuario", "Rechercher par identifiant", "Nach Nutzer-ID suchen", "Pesquisar por ID de usuário", "Поиск по ID пользователя", "البحث بمعرف المستخدم", "यूज़र ID से खोजें", "Cari dengan ID pengguna", "Tìm theo ID người dùng", "ค้นหาด้วย ID ผู้ใช้", "Kullanıcı kimliğiyle ara"],
        "communityTech": ["みんなの最新技術", "Community's latest tech", "大家的最新技术", "大家的最新技術", "모두의 최신 기술", "Última tecnología de la comunidad", "Dernières technologies de la communauté", "Neueste Technik der Community", "Tecnologia mais recente da comunidade", "Новейшие технологии сообщества", "أحدث تقنيات المجتمع", "समुदाय की नवीनतम तकनीक", "Teknologi terbaru komunitas", "Công nghệ mới nhất của cộng đồng", "เทคโนโลยีล่าสุดของชุมชน", "Topluluğun en yeni teknolojisi"],
        "gallery": ["作品ギャラリー", "Works gallery", "作品画廊", "作品畫廊", "작품 갤러리", "Galería de obras", "Galerie d'œuvres", "Werkgalerie", "Galeria de obras", "Галерея работ", "معرض الأعمال", "कृतियों की गैलरी", "Galeri karya", "Thư viện tác phẩm", "แกลเลอรีผลงาน", "Çalışmalar galerisi"],
        "reviewsRevenue": ["レビュー・コピー数・収益", "Reviews, copies & revenue", "评价、复制数与收益", "評價、複製數與收益", "리뷰·복제 수·수익", "Reseñas, copias e ingresos", "Avis, copies et revenus", "Bewertungen, Kopien & Erlöse", "Avaliações, cópias e receita", "Отзывы, копии и доход", "التقييمات والنسخ والأرباح", "समीक्षा, कॉपी और आय", "Ulasan, salinan & pendapatan", "Đánh giá, bản sao & doanh thu", "รีวิว จำนวนคัดลอกและรายได้", "Yorumlar, kopyalar ve gelir"],
        "notices": ["お知らせ", "Notices", "通知", "通知", "알림", "Avisos", "Annonces", "Mitteilungen", "Avisos", "Объявления", "الإعلانات", "सूचनाएँ", "Pengumuman", "Thông báo", "ประกาศ", "Duyurular"],
        "phoneCleanup": ["容量を空ける", "Free up storage", "手机容量整理", "手機容量整理", "휴대폰 용량 정리", "Limpieza del almacenamiento", "Nettoyage du stockage du téléphone", "Handyspeicher bereinigen", "Limpeza do armazenamento", "Очистка памяти телефона", "تنظيف مساحة الهاتف", "फ़ोन स्टोरेज सफ़ाई", "Bersihkan penyimpanan ponsel", "Dọn dẹp dung lượng điện thoại", "ล้างพื้นที่จัดเก็บในมือถือ", "Telefon depolamasını temizle"],
        "usefulTools": ["毎日の便利ツール", "Everyday tools", "日常实用工具", "日常實用工具", "매일 쓰는 편리 도구", "Herramientas diarias", "Outils du quotidien", "Alltagswerkzeuge", "Ferramentas do dia a dia", "Повседневные инструменты", "أدوات يومية", "रोज़ के उपकरण", "Alat sehari-hari", "Công cụ hằng ngày", "เครื่องมือประจำวัน", "Günlük araçlar"],
        "improve7": ["覚えて先回り", "Remember & anticipate", "步骤记忆与离线使用", "步驟記憶與離線使用", "절차 기억과 오프라인", "Pasos recordados y uso sin conexión", "Étapes mémorisées et hors ligne", "Gemerkte Schritte & Offline-Nutzung", "Passos lembrados e uso offline", "Запомненные шаги и офлайн", "الخطوات المحفوظة والاستخدام دون اتصال", "याद किए चरण और ऑफ़लाइन उपयोग", "Langkah teringat & penggunaan offline", "Bước đã nhớ & dùng ngoại tuyến", "ขั้นตอนที่จำและการใช้ออฟไลน์", "Hatırlanan adımlar ve çevrimdışı kullanım"],
        "summary": ["文章・会話の要約", "Summarize text & chats", "文章与对话摘要", "文章與對話摘要", "글·대화 요약", "Resumir texto y chats", "Résumer texte et discussions", "Text & Chats zusammenfassen", "Resumir texto e conversas", "Сводка текста и чатов", "تلخيص النص والمحادثات", "पाठ और चैट का सारांश", "Ringkas teks & obrolan", "Tóm tắt văn bản & trò chuyện", "สรุปข้อความและแชท", "Metin ve sohbetleri özetle"],
        "photoVideo": ["写真・動画を送る", "Send a photo or video", "发送照片或视频", "傳送照片或影片", "사진·동영상 보내기", "Enviar foto o video", "Envoyer une photo ou vidéo", "Foto oder Video senden", "Enviar foto ou vídeo", "Отправить фото или видео", "إرسال صورة أو فيديو", "फ़ोटो या वीडियो भेजें", "Kirim foto atau video", "Gửi ảnh hoặc video", "ส่งรูปหรือวิดีโอ", "Fotoğraf veya video gönder"],
        "fileSend": ["ファイルを送る", "Send a file", "发送文件", "傳送檔案", "파일 보내기", "Enviar un archivo", "Envoyer un fichier", "Datei senden", "Enviar um arquivo", "Отправить файл", "إرسال ملف", "फ़ाइल भेजें", "Kirim berkas", "Gửi tệp", "ส่งไฟล์", "Dosya gönder"],
    ]

    static func label(_ key: String) -> String {
        let code = AureaAgentNext.normalizeLang(
            UserDefaults.standard.string(
                forKey: AureaAgentNext.languageDefaultsKey))
        let index = languages.firstIndex(of: code) ?? 0
        guard let row = table[key], index < row.count
        else { return key }
        return row[index]
    }

    // MARK: - Menu catalog (2026-12-26 reorg)
    // Top-left menu categories; the chat "+" keeps
    // only photo/video, file and voice memo. Item id
    // doubles as the label key above.
    struct MenuItem: Identifiable, Equatable {
        let id: String
        let category: String
        let icon: String
        let preparing: Bool
    }

    static let categories = ["earn", "agent",
        "community", "useful", "settings", "safety"]

    static func categoryLabelKey(_ category: String)
        -> String {
        switch category {
        case "earn": return "catEarn"
        case "agent": return "catAgent"
        case "community": return "catCommunity"
        case "useful": return "catUseful"
        case "safety": return "catSafety"
        default: return "settings"
        }
    }

    static let items: [MenuItem] = [
        MenuItem(id: "talkCashback", category: "earn",
            icon: "bubble.left.and.bubble.right", preparing: true),
        MenuItem(id: "earnRoutes", category: "earn",
            icon: "arrow.triangle.branch", preparing: true),
        MenuItem(id: "affiliateAuto", category: "earn",
            icon: "link", preparing: true),
        MenuItem(id: "freeBenefits", category: "earn",
            icon: "gift", preparing: true),
        MenuItem(id: "copyRevenue", category: "earn",
            icon: "doc.on.doc", preparing: true),
        MenuItem(id: "gpuSharing", category: "earn",
            icon: "cpu", preparing: true),
        MenuItem(id: "sellDesk", category: "earn",
            icon: "briefcase", preparing: true),
        MenuItem(id: "credits", category: "earn",
            icon: "creditcard", preparing: true),
        MenuItem(id: "inviteCode", category: "earn",
            icon: "gift.fill", preparing: false),
        MenuItem(id: "autoLearn", category: "agent",
            icon: "brain.head.profile", preparing: false),
        MenuItem(id: "commandTower", category: "agent",
            icon: "building.2", preparing: true),
        MenuItem(id: "agentInbox", category: "agent",
            icon: "tray.full", preparing: true),
        MenuItem(id: "agentNotifications", category: "agent",
            icon: "bell.badge", preparing: true),
        MenuItem(id: "cloudWindows", category: "agent",
            icon: "cloud", preparing: true),
        MenuItem(id: "agentFleet", category: "agent",
            icon: "desktopcomputer", preparing: true),
        MenuItem(id: "bulkAccount", category: "agent",
            icon: "person.crop.circle.badge.plus", preparing: true),
        MenuItem(id: "connector", category: "agent",
            icon: "puzzlepiece.extension", preparing: false),
        MenuItem(id: "services", category: "agent",
            icon: "square.grid.3x3", preparing: false),
        MenuItem(id: "schedule", category: "agent",
            icon: "calendar.badge.clock", preparing: true),
        MenuItem(id: "features", category: "agent",
            icon: "square.grid.2x2", preparing: false),
        MenuItem(id: "phoneDesk", category: "agent",
            icon: "phone", preparing: true),
        MenuItem(id: "browserAi", category: "agent",
            icon: "safari", preparing: true),
        MenuItem(id: "quickTalk", category: "agent",
            icon: "mic.fill", preparing: true),
        MenuItem(id: "workLog", category: "agent",
            icon: "clock.arrow.circlepath", preparing: true),
        MenuItem(id: "phonePc", category: "agent",
            icon: "laptopcomputer.and.iphone", preparing: true),
        MenuItem(id: "complexOps", category: "agent",
            icon: "list.number", preparing: true),
        MenuItem(id: "friends", category: "community",
            icon: "person.2", preparing: false),
        MenuItem(id: "openRooms", category: "community",
            icon: "person.3", preparing: false),
        MenuItem(id: "userIdSearch", category: "community",
            icon: "person.crop.circle.badge.magnifyingglass", preparing: false),
        MenuItem(id: "communityTech", category: "community",
            icon: "sparkles", preparing: true),
        MenuItem(id: "gallery", category: "community",
            icon: "photo.on.rectangle", preparing: true),
        MenuItem(id: "reviewsRevenue", category: "community",
            icon: "star.bubble", preparing: true),
        MenuItem(id: "shared", category: "community",
            icon: "person.2.fill", preparing: false),
        MenuItem(id: "lineMessage", category: "community",
            icon: "message.fill", preparing: false),
        MenuItem(id: "locationShare", category: "community",
            icon: "location.fill", preparing: true),
        MenuItem(id: "today", category: "useful",
            icon: "sun.max", preparing: false),
        MenuItem(id: "notices", category: "useful",
            icon: "bell", preparing: false),
        MenuItem(id: "phoneCleanup", category: "useful",
            icon: "internaldrive", preparing: false),
        MenuItem(id: "usefulTools", category: "useful",
            icon: "wrench.and.screwdriver.fill", preparing: false),
        MenuItem(id: "improve7", category: "useful",
            icon: "bookmark.fill", preparing: true),
        MenuItem(id: "memory", category: "useful",
            icon: "brain.head.profile", preparing: false),
        MenuItem(id: "summary", category: "useful",
            icon: "list.bullet.rectangle", preparing: false),
        MenuItem(id: "voiceMemo", category: "useful",
            icon: "waveform", preparing: false),
        MenuItem(id: "help", category: "useful",
            icon: "questionmark.circle", preparing: false),
        MenuItem(id: "profile", category: "settings",
            icon: "person.crop.circle", preparing: false),
        MenuItem(id: "place", category: "settings",
            icon: "location", preparing: false),
        MenuItem(id: "setup", category: "settings",
            icon: "wrench.and.screwdriver", preparing: false),
        MenuItem(id: "detailsHistory", category: "settings",
            icon: "list.bullet", preparing: false),
        MenuItem(id: "appStore", category: "settings",
            icon: "arrow.down.app", preparing: true),
        MenuItem(id: "approvalSafety", category: "safety",
            icon: "shield.lefthalf.filled", preparing: false),
        MenuItem(id: "approvals", category: "safety",
            icon: "checkmark.shield", preparing: false),
        MenuItem(id: "screenShare", category: "safety",
            icon: "rectangle.on.rectangle", preparing: false),
        MenuItem(id: "emergencyStop", category: "safety",
            icon: "octagon.fill", preparing: false),
    ]

    static func item(_ id: String) -> MenuItem? {
        items.first { $0.id == id }
    }

    /// Row label without the （準備中） suffix; the
    /// preparing pill carries that state instead.
    static func displayLabel(_ item: MenuItem) -> String {
        stripPreparingSuffix(label(item.id))
    }

    static func stripPreparingSuffix(
        _ text: String
    ) -> String {
        var out = text
        for suffix in ["（準備中）", " (coming soon)",
                       "（准备中）", "（準備中）",
                       " (준비 중)", " (pronto)",
                       " (bientôt)", " (bald)",
                       " (em breve)", " (скоро)",
                       " (قريبًا)", " (जल्द)",
                       " (segera)", " (sắp có)",
                       " (เร็ว ๆ นี้)", " (yakında)"] {
            if out.hasSuffix(suffix) {
                out = String(out.dropLast(suffix.count))
                break
            }
        }
        return out
    }

    /// Thin preparing items hidden from the menu
    /// (2026-12-27 burndown): no backend yet or
    /// rate undecided. Code stays; remove an id
    /// here when the feature really works.
    static let hiddenIds: Set<String> = [
        "bulkAccount", "communityTech", "gallery",
        "reviewsRevenue", "copyRevenue",
        "freeBenefits", "agentFleet",
        "commandTower",
    ]

    static var visibleItems: [MenuItem] {
        items.filter { !hiddenIds.contains($0.id) }
    }

    /// Name search over the displayed labels.
    /// Empty query returns every visible item.
    static func filtered(
        query: String,
        labelFor: (MenuItem) -> String
    ) -> [MenuItem] {
        let q = query.trimmingCharacters(
            in: .whitespacesAndNewlines)
            .lowercased()
        guard !q.isEmpty else { return visibleItems }
        return visibleItems.filter {
            labelFor($0).lowercased().contains(q)
                || label($0.id).lowercased()
                    .contains(q)
        }
    }

    // よく使う: on-device tap counts only.
    static let frequentDefaults = ["today", "credits",
        "notices", "approvals"]
    static let frequentStorageKey =
        "aurea.menu.frequentCounts.v1"
    static let frequentLimit = 4

    static func frequentIds(
        counts: [String: Int],
        limit: Int = frequentLimit
    ) -> [String] {
        let order = Dictionary(uniqueKeysWithValues:
            items.enumerated().map { ($1.id, $0) })
        let used = visibleItems.map(\.id)
            .filter { (counts[$0] ?? 0) > 0 }
            .sorted {
                let a = counts[$0] ?? 0
                let b = counts[$1] ?? 0
                if a != b { return a > b }
                return (order[$0] ?? 0) < (order[$1] ?? 0)
            }
        var out = Array(used.prefix(limit))
        for id in frequentDefaults
        where out.count < limit && !out.contains(id) {
            out.append(id)
        }
        return out
    }

    static func loadFrequentCounts(
        defaults: UserDefaults = .standard
    ) -> [String: Int] {
        guard let raw = defaults.dictionary(
            forKey: frequentStorageKey)
        else { return [:] }
        var out: [String: Int] = [:]
        for (key, value) in raw {
            if let n = value as? Int, n > 0 {
                out[key] = n
            }
        }
        return out
    }

    @discardableResult
    static func recordUse(
        _ id: String,
        defaults: UserDefaults = .standard
    ) -> [String: Int] {
        var counts = loadFrequentCounts(
            defaults: defaults)
        guard item(id) != nil else { return counts }
        counts[id, default: 0] += 1
        defaults.set(counts, forKey: frequentStorageKey)
        return counts
    }
}
