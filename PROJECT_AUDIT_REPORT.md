# المرحلة الأولى: تقرير فحص المشروع واستخراج جميع الـFeatures — تطبيق شقردي (Shgarde)

> **تاريخ الفحص:** 2026-12-15  
> **نطاق الفحص:** فحص شامل للمشروع بالكامل (`lib/`, `android/`, `ios/`, `macos/`, `linux/`, `assets/`, `dummy_assets/`, `test/`, `pubspec.yaml`, ملفات الإعدادات والـCI).  
> **طبيعة التقرير:** خريطة استكشاف وتحليل (Project Audit) لتجهيز خطة تحسين UI/UX لكل Feature على حدة لاحقًا دون المساس بكود التطبيق أو هويته البصرية أو وظائفه.

---

### 1. نظرة عامة على المشروع

#### نوع التطبيق ووظيفته
- **اسم التطبيق والعلامة التجارية:** **Shgarde / شقردي** (موقع الـBackend: `https://shgarde.com/api/v2`، السوق المستهدف الأساسي: الكويت برمز اتصال افتراضي `+965` ورقم واتساب `96566907790` وعملة التتبع التسويقي `KWD`).
- **الأصل البرمجي:** تطبيق تجارة إلكترونية متعدد البائعين (Multi-vendor E-commerce) مبني على قالب **Active eCommerce CMS Flutter App** (اسم الحزمة في [pubspec.yaml](pubspec.yaml) لا يزال `active_ecommerce_cms_demo_app` بإصدار `3.5.13+19`) مع تخصيصات خاصة بـShgarde مثل **شورتس وعروض الفيديو**، **زر واتساب العائم**، و**تتبع الأحداث التسويقية لـMeta وTikTok**.
- **الوظائف الجوهرية:** تصفح واكتشاف المنتجات والأقسام والماركات، البحث والفلترة، عروض الفلاش وعروض اليوم، شورتس الفيديو، تفاصيل المنتجات والتقييمات، السلة وإتمام الطلب (للعملاء المسجلين والضيوف)، بوابات الدفع، إدارة الطلبات والاسترجاع، العناوين والخرائط، المحفظة ونقاط الولاء والكوبونات، المتاجر والدردشة والإشعارات، بالإضافة إلى وحدات/إضافات (Addons) مفعّلة ديناميكيًا من السيرفر مثل المزادات، الإعلانات المبوبة، البيع بالجملة، والمنتجات الرقمية.

#### التقنيات الأساسية المستخدمة
- **الإطار واللغة:** Flutter (Dart SDK `>=3.4.0 <4.0.0`)، إجمالي **369 ملف Dart** داخل `lib/`.
- **إدارة الحالة (State Management):** خليط هجين بين:
  - `Provider` (`ChangeNotifierProvider` داخل `MultiProvider` في [lib/main.dart](lib/main.dart#L293-L307)) لعدد 10 Providers/Presenters فقط.
  - `SharedValue` (`shared_value` فوق `shared_preferences`) لتخزين ومشاركة 33 متغيرًا عالميًا (حالة الجلسة، اللغة، العملة، وحالات الـAddons وإعدادات العمل).
  - `StatefulWidget` + `setState()` بشكل مباشر داخل أغلب شاشات التطبيق.
  - **لا يوجد** `Bloc` أو `Cubit` أو `Riverpod` أو `GetX` في المشروع.
- **التنقل (Navigation):** نظام هجين يجمع بين `GoRouter` (للـDeep Links وبعض المسارات المسماة في [lib/main.dart](lib/main.dart#L97-L259))، و`Navigator.push` / `MaterialPageRoute`، وغلاف [AIZRoute](lib/custom/aiz_route.dart)، و`OneContext` (للإشعارات والـOverlays والـToasts).
- **طبقة الشبكة:** `http` مغلّف عبر [ApiRequest](lib/repositories/api-request.dart) و[AIZApiResponse](lib/repositories/aiz_api_response.dart) مع Middlewares لفحص وضع الصيانة وحظر المستخدم (`MaintenanceMiddleware`، `BannedUser`).
- **التعريب (Localization):** `intl_utils` مع ملفَّي [lib/l10n/intl_ar.arb](lib/l10n/intl_ar.arb) و[lib/l10n/intl_en.arb](lib/l10n/intl_en.arb) (764 مفتاحًا في كل لغة، مع دعم RTL افتراضيًا للعربية).
- **الخدمات والمنصات الخارجية:** Firebase Core & Messaging (`firebase_messaging` + `flutter_local_notifications`)، Google Sign-In، Facebook Auth & App Events، Sign in with Apple، TikTok Business SDK (عبر `MethodChannel` باسم `shgarde/marketing_analytics`)، App Tracking Transparency (iOS)، Google Maps & Place Picker، `webview_flutter`، `flutter_downloader`، `flutter_html`.

#### ملخص Architecture المشروع وحالة المنصات والاختبارات
- **النمط المعماري:** بنية **Layer-by-Type** تقليدية (وليست Feature-first Clean Architecture):
  - `lib/screens/`: الشاشات (112 ملفًا موزعة جزئيًا في مجلدات فرعية).
  - `lib/repositories/`: طبقة استدعاء REST APIs (39 ملفًا).
  - `lib/data_model/`: نماذج استجابات JSON اليدوية (103 ملفات — بدون Use Cases أو Domain Layer).
  - `lib/presenter/` و`lib/providers/`: طبقة `ChangeNotifier` (9 ملفات، بالإضافة إلى `PhotoProvider` و`MyClassifiedProvider`).
  - `lib/custom/` و`lib/ui_elements/`: مكونات واجهة مشتركة وخاصة بالشاشات (53 ملفًا).
  - `lib/helpers/` و`lib/middlewares/` و`lib/services/`: أدوات مساعدة وحراسة استجابات/مسارات وخدمات تقنية.
- **حالة المنصات خارج `lib/`:**
  - **Android** ([build.gradle.kts](android/app/build.gradle.kts)، [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml)، [MainActivity.kt](android/app/src/main/kotlin/com/jomlah/android/MainActivity.kt)): مهيّأ بهوية `com.shgrade.android` (`compileSdk 36`، Firebase مشروع `shgradenew`، Facebook SDK، TikTok SDK). **ملاحظات مهمة:** مفتاح Google Maps فارغ (`""`) في Manifest، `AD_ID` محذوف صراحة، `MainActivity.kt` موجود في مسار قديم `com/jomlah/android` بينما الـpackage هو `com.shgrade.android`، ملفات التوقيع `android/key.properties` و`android/app/shgrade-keystore.jks` و`new_jomlah.jks` متتبعة في Git، و`key.properties` يشير لمسار Linux ثابت، وهناك عدم تطابق اسم معامل في `identifyTikTok` (`name` في Android مقابل `externalUserName` في Dart وiOS).
  - **iOS** ([Info.plist](ios/Runner/Info.plist)، [AppDelegate.swift](ios/Runner/AppDelegate.swift)، [Podfile](ios/Podfile)، [codemagic.yaml](codemagic.yaml)): مهيّأ بهوية `com.shgradenew.app` (iOS 15+، ATT، Apple Sign-In، TikTok SDK، مفتاح Google Maps مدمج في `AppDelegate.swift`). **ملاحظات مهمة:** إعدادات Facebook (`FacebookAppID`/`ClientToken`/URL scheme) غائبة من `Info.plist`، و`GIDClientID` ما زال يعود لمشروع Firebase القديم `jomlahcom` (`522961363699`)، ومفتاح `NSPhotoLibraryUsageDescription` مكرر مرتين، وملف `TikTokSecrets.xcconfig` غير موجود محليًا.
  - **macOS / Linux / Web / Windows:** لا يوجد `web/` ولا `windows/`؛ أما `macos/` و`linux/` فهما قوالب Flutter افتراضية غير مخصصة (`com.example.activeEcommerceCmsDemoApp`).
  - **ملف [firebase.json](firebase.json) الجذري:** قديم ويشير لمشروع `jomlahcom` بينما `google-services.json` و`GoogleService-Info.plist` و`lib/firebase_options.dart` تشير إلى `shgradenew`.
  - **الاختبارات (`test/`):** يحتوي [test/widget_test.dart](test/widget_test.dart) على اختبار العداد الافتراضي لقالب Flutter فقط (غير متوافق مع التطبيق الفعلي).

---

### 2. خريطة جميع الـFeatures

| # | Feature | وظيفتها | الشاشات | الحالة |
|---:|---|---|---|---|
| 1 | شاشة البداية وتهيئة التطبيق (Splash & Bootstrap) | عرض شاشة الترحيب وتحميل الجلسة واللغة والعملة وإعدادات المتجر والإضافات | `Index`, `SplashScreen` *(مع استبعاد `Splash` غير المستخدمة)* | مكتملة |
| 2 | المصادقة واستعادة الحساب (Authentication & Recovery) | تسجيل الدخول (بريد/هاتف/Social)، إنشاء حساب، تأكيد OTP، واستعادة كلمة المرور | `Login`, `Registration`, `Otp`, `PasswordForget`, `PasswordOtp` | جزئية |
| 3 | الشاشة الرئيسية والاكتشاف (Home & Storefront) | واجهة التسوق الرئيسية مع شريط التنقل السفلي والسلايدرات والبانرات والأقسام والمنتجات | `Main`, `Home` | مكتملة (مع ملاحظات معمارية) |
| 4 | شورتس وعروض الفيديو (Shgarde Shorts & Video Offers) | عرض قائمة عروض الفيديو القصيرة في الرئيسية وتشغيلها داخل صفحة العروض | `ShortsScreen` *(وقسم `ShgardeShortsSection` داخل `Home`)* | مكتملة |
| 5 | تصفح الأقسام والماركات (Categories & Brands) | استعراض التصنيفات الرئيسية والفرعية وعرض منتجات كل قسم أو ماركة | `CategoryList`, `CategoryProducts`, `BrandProducts` | جزئية |
| 6 | البحث والفلترة (Search & Filtering) | البحث والاقتراحات والفرز والفلترة للمنتجات والمتاجر والماركات | `Filter` | جزئية |
| 7 | العروض والمجموعات الخاصة (Deals & Collections) | عروض الفلاش بالعداد التنازلي، عروض اليوم، الأكثر مبيعًا، آخر المشاهدات، والجملة | `FlashDealList`, `FlashDealProducts`, `TodaysDealProducts`, `TopSellingProducts`, `LastViewProduct`, `WholesalesScreen` | جزئية |
| 8 | تفاصيل المنتج والتقييمات (Product Details & Reviews) | عرض صور ومواصفات وخيارات وأسعار المنتج، الإضافة للسلة/المفضلة، الفيديو، والتقييمات | `ProductDetails`, `ProductReviews`, `VideoDescriptionScreen` | مكتملة (مع ملاحظات تقنية) |
| 9 | المنتجات الرقمية والتنزيلات (Digital Products & Downloads) | تصفح وشراء المنتجات الرقمية وعرض/تنزيل المشتريات الرقمية | `DigitalProducts`, `DigitalProductDetails`, `PurchasedDigitalProducts` | جزئية |
| 10 | سلة التسوق (Shopping Cart) | عرض منتجات السلة مجمّعة حسب البائع وتعديل الكميات والحذف والانتقال للشحن | `Cart` | مكتملة |
| 11 | إتمام الطلب والشحن والدفع (Checkout, Shipping & Payments) | اختيار عنوان التوصيل أو إدخال عنوان الضيف، اختيار الشحن/الاستلام، الكوبون، والدفع | `SelectAddress`, `GuestCheckoutAddress`, `ShippingInfo`, `Checkout`, و17 شاشة بوابة دفع فاعلة (أبرزها `MyFatooraScreen`, `OfflineScreen`) | جزئية |
| 12 | إدارة الطلبات والاسترجاع (Orders & Refunds) | عرض سجل الطلبات وتفاصيلها، التتبع الزمني، الإلغاء، إعادة الطلب، الفاتورة، وطلبات الاسترجاع | `OrderList`, `OrderDetails`, `RefundRequest` | جزئية |
| 13 | قائمة المفضلة (Wishlist) | عرض المنتجات التي أضافها المستخدم للمفضلة | `Wishlist` | جزئية |
| 14 | العناوين وتحديد الموقع (Addresses & Map Location) | إضافة وتعديل وحذف عناوين الشحن، تعيين الافتراضي، وتحديد الإحداثيات على الخريطة | `Address`, `MapLocation` | جزئية |
| 15 | الملف الشخصي والإعدادات (Profile & App Settings) | مركز حساب المستخدم، تعديل البيانات وكلمة المرور، تغيير اللغة والعملة، وحذف الحساب | `Profile`, `Settings`, `ProfileEdit`, `ChangeLanguage`, `CurrencyChange` | جزئية |
| 16 | المحفظة ونقاط الولاء (Wallet & Club Points) | عرض رصيد وسجل المحفظة وإعادة شحنها، وعرض نقاط الولاء وتحويلها للمحفظة | `Wallet`, `Clubpoint` | جزئية |
| 17 | الكوبونات (Coupons) | استعراض كوبونات الخصم ونسخ الكود وتصفح المنتجات المشمولة بكل كوبون | `Coupons`, `CouponProducts` | جزئية |
| 18 | المتاجر والمتاجر المتابَعة (Sellers & Followed Sellers) | تصفح صفحة كل متجر ومنتجاته ومتابعته وإدارة قائمة المتاجر المتابَعة | `SellerDetails`, `FollowedSellers` *(مع استبعاد `TopSellers` غير المستخدمة)* | جزئية |
| 19 | المحادثات والتواصل المباشر (Seller Chat & WhatsApp) | مراسلة البائعين داخل التطبيق + زر تواصل فوري عبر واتساب | `MessengerList`, `Chat` + `WhatsAppFloatingButton` | جزئية |
| 20 | الإشعارات داخل التطبيق (In-App Notifications) | عرض قائمة إشعارات الحساب، التنقل منها للطلبات/الروابط، وتحديد/حذف جماعي | `NotificationList` | جزئية |
| 21 | الإعلانات المبوبة وباقات العملاء ورفع الملفات (Classifieds & Packages) | تصفح وإضافة وتعديل وإدارة إعلانات العملاء المبوبة، شراء باقات النشر، ومدير الملفات المرفوعة | `ClassifiedAds`, `MyClassifiedAds`, `ClassifiedAdsDetails`, `ClassifiedProductAdd`, `ClassifiedProductEdit`, `UpdatePackage`, `UploadFile` | جزئية |
| 22 | المزادات (Auctions) | تصفح منتجات المزادات، تقديم المزايدات، متابعة المزايدات وسجل مشتريات المزادات | `AuctionProducts`, `AuctionProductsDetails`, `AuctionBiddedProducts`, `AuctionPurchaseHistory` | جزئية |
| 23 | المدونة (Blog) | استعراض قائمة مقالات المدونة وقراءة تفاصيل المقال | `BlogListScreen`, `BlogDetailsScreen` | جزئية |

---

### 3. التفاصيل الكاملة لكل Feature

#### Feature 1: شاشة البداية وتهيئة التطبيق (Splash & App Bootstrap)
1. **الاسم:** شاشة البداية وتهيئة التطبيق (Splash & App Bootstrap).
2. **الوصف:** تعرض شاشة الترحيب المتحركة بشعار Shgarde ريثما يتم تحميل بيانات الجلسة المخزنة واللغة والعملة وإعدادات المتجر والإضافات، ثم تنتقل تلقائيًا إلى الهيكل الرئيسي `Main`.
3. **الشاشات التابعة:** `Index`، `SplashScreen`. *(ملف [lib/screens/splash.dart](lib/screens/splash.dart) غير مستخدم إطلاقًا).*
4. **أهم الملفات والمسارات:** [lib/screens/index.dart](lib/screens/index.dart)، [lib/screens/splash_screen.dart](lib/screens/splash_screen.dart)، [lib/helpers/addons_helper.dart](lib/helpers/addons_helper.dart)، [lib/helpers/business_setting_helper.dart](lib/helpers/business_setting_helper.dart).
5. **المكونات والـWidgets:** `LayoutBuilder`, `FadeTransition`, `SlideTransition`, `ScaleTransition`, `Hero`, `PackageInfo`.
6. **إدارة الحالة:** محلية عبر `setState()` مع استدعاء `CurrencyPresenter` و`LocaleProvider` وتحديث `SystemConfig.isShownSplashScreed`.
7. **مصدر البيانات:** **API + Local Storage** (`SharedValue.load()` للـ`access_token` واللغة والعملة، بالإضافة لطلبات `/auth/info`، `/addons`، `/business-settings`، `/currencies`).
8. **نقطة الوصول:** المسار الجذري `/` في `GoRouter` ([lib/main.dart](lib/main.dart#L102-L105)).
9. **الحالة الحالية:** **مكتملة** — تعمل مع حماية `try/catch` حول كل خطوة تهيئة حتى لا يتوقف التطبيق عند فشل خدمة فرعية، ثم تنتقل إلى `Main` بعد ثانيتين. *(ملاحظة: يتم حفظ flags الـAddons وBusiness Settings في الذاكرة فقط دون `.save()`، و[lib/presenter/currency_presenter.dart](lib/presenter/currency_presenter.dart#L18-L23) يعيد تعيين العملة للافتراضية عند كل إقلاع).*

---

#### Feature 2: المصادقة واستعادة الحساب (Authentication & Account Recovery)
1. **الاسم:** المصادقة واستعادة الحساب (Authentication & Account Recovery).
2. **الوصف:** تسجيل الدخول بالبريد أو الهاتف (افتراضيًا الكويت `+965`) أو عبر Apple / Google / Facebook، إنشاء حساب جديد مع قبول الشروط وreCAPTCHA، التحقق برمز OTP، واستعادة كلمة المرور.
3. **الشاشات التابعة:** `Login`، `Registration`، `Otp`، `PasswordForget`، `PasswordOtp`.
4. **أهم الملفات والمسارات:** [lib/screens/auth/login.dart](lib/screens/auth/login.dart)، [lib/screens/auth/registration.dart](lib/screens/auth/registration.dart)، [lib/screens/auth/otp.dart](lib/screens/auth/otp.dart)، [lib/screens/auth/password_forget.dart](lib/screens/auth/password_forget.dart)، [lib/screens/auth/password_otp.dart](lib/screens/auth/password_otp.dart)، [lib/repositories/auth_repository.dart](lib/repositories/auth_repository.dart)، [lib/ui_elements/auth_ui.dart](lib/ui_elements/auth_ui.dart).
5. **المكونات والـWidgets:** `AuthScreen.buildScreen`، `CustomInternationalPhoneNumberInput` ([lib/custom/intl_phone_input.dart](lib/custom/intl_phone_input.dart))، `Captcha` ([lib/custom/google_recaptcha.dart](lib/custom/google_recaptcha.dart))، `SignInWithAppleButton`، `FlipCard`، `CommonWebviewScreen` (للشروط والخصوصية)، `Btn`, `InputDecorations`, `Loading`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`) + حفظ الجلسة عبر [AuthHelper](lib/helpers/auth_helper.dart) وتحديث `SharedValue` و`SystemConfig.systemUser`.
7. **مصدر البيانات:** **API + Local Storage** (`/auth/login`, `/auth/social-login`, `/auth/signup`, `/auth/confirm_code`, `/auth/resend_code`, `/auth/password/forget_request`, `/auth/password/confirm_reset`, `/auth/password/resend_code`, `/countries`, `/profile/update-device-token` + `AnalyticsTrackerService` + حفظ التوكن والبيانات محليًا).
8. **نقطة الوصول:**
   - GoRouter: `/users/login` و`/users/registration` ([lib/main.dart](lib/main.dart#L138-L144)).
   - تلقائيًا عبر `AuthMiddleware` عند زيارة مسارات محمية، أو `AIZRoute` للتحويل إلى `Otp` عند عدم تفعيل البريد، أو الضغط على الهيدر في `Profile` أو تبويب `Cart` (عند تعطيل الشراء كضيف).
   - أزرار الدخول الاجتماعي مرتبطة بـ`allow_google_login.$` و`allow_facebook_login.$` و`allow_twitter_login.$` (و`Platform.isIOS` لـApple).
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - في [lib/screens/auth/registration.dart](lib/screens/auth/registration.dart#L38): `_register_by` ثابت على `"phone"` رغم عرض حقل البريد الإلكتروني في الواجهة دون إرساله فعليًا؛ ولا يوجد مسار انتقال بديل إذا كان `mail_verification_status.$` معطلاً مع تسجيل بالبريد.
   - في [lib/screens/auth/login.dart](lib/screens/auth/login.dart#L860-L872): تسجيل Twitter معلق بالكامل (`onPressedTwitterLogin` معلق) رغم ظهور الأيقونة عند تفعيل `allow_twitter_login.$`؛ كما أن إعدادات Facebook غائبة عن `Info.plist` على iOS.
   - في [lib/screens/auth/password_forget.dart](lib/screens/auth/password_forget.dart#L86) و[lib/screens/auth/password_otp.dart](lib/screens/auth/password_otp.dart#L108): لا يتم تمرير `email_or_code` لصفحة `PasswordOtp` مما يرسل `null` عند إعادة إرسال الكود؛ كما أن `AuthRepository.getPasswordForgetResponse` يستدعي `cleanInput` التي تزيل `+` من أرقام الهواتف، وملف [lib/notes](lib/notes#L14) يوثّق وجود مشكلة في إرسال كود استعادة كلمة المرور.

---

#### Feature 3: الشاشة الرئيسية والاكتشاف (Home & Storefront Discovery)
1. **الاسم:** الشاشة الرئيسية والاكتشاف (Home & Storefront Discovery).
2. **الوصف:** الغلاف الرئيسي للتطبيق (`Main` بشريط تنقل سفلي من 4 تبويبات) والشاشة الرئيسية `Home` التي تعرض شريط البحث، سلايدر العروض، قائمة الاختصارات السريعة، البانر الأول، قسم الشورتس، الأقسام المميزة، بانر عروض الفلاش، البانر المفرد الثاني، المنتجات المميزة، وشبكة كل المنتجات مع التحميل التدريجي (Pagination) والسحب للتحديث.
3. **الشاشات التابعة:** `Main`، `Home`.
4. **أهم الملفات والمسارات:** [lib/screens/main.dart](lib/screens/main.dart)، [lib/screens/home.dart](lib/screens/home.dart)، [lib/presenter/home_presenter.dart](lib/presenter/home_presenter.dart)، [lib/custom/home_carousel_slider.dart](lib/custom/home_carousel_slider.dart)، [lib/custom/home_banner_one.dart](lib/custom/home_banner_one.dart)، [lib/custom/home_search_box.dart](lib/custom/home_search_box.dart)، [lib/custom/feature_categories_widget.dart](lib/custom/feature_categories_widget.dart)، [lib/custom/featured_product_horizontal_list_widget.dart](lib/custom/featured_product_horizontal_list_widget.dart)، [lib/custom/flash deals banner/flash_deal_banner.dart](lib/custom/flash%20deals%20banner/flash_deal_banner.dart)، [lib/custom/home_all_products_2.dart](lib/custom/home_all_products_2.dart)، [lib/single_banner/sincle_banner_page.dart](lib/single_banner/sincle_banner_page.dart)، [lib/single_banner/photo_provider.dart](lib/single_banner/photo_provider.dart)، [lib/repositories/sliders_repository.dart](lib/repositories/sliders_repository.dart).
5. **المكونات والـWidgets:** `BottomNavigationBar`، `badges.Badge`، `CustomScrollView`/`SliverList`، `ListenableBuilder`، `CarouselSlider`، `MiniProductCard`، `ProductCardBlack`، `PhotoWidget`، `ShgardeShortsSection`، `PiratedWidget`، `ShimmerHelper`.
6. **إدارة الحالة:** `HomePresenter` (`ChangeNotifier` — مع ملاحظة أن `Home` تنشئ نسخة محلية `final HomePresenter homeData = HomePresenter()` بدل استخدام النسخة المسجلة في `MultiProvider`)، و`PhotoProvider`، و`CartCounter` (للشارة في شريط التنقل السفلي).
7. **مصدر البيانات:** **API** (`/sliders`, `/banners-one`, `/banners-two`, `/flash-deals-banners`, `/categories/featured`, `/products/featured`, `/products/search`, `/products/todays-deal`, `/flash-deals`, `/cart-count`) + flags محلية (`vendor_system.$`, `guest_checkout_status.$`).
8. **نقطة الوصول:** الشاشة الافتراضية فور انتهاء `SplashScreen` داخل `Index` (التبويب `0` في `Main`).
9. **الحالة الحالية:** **مكتملة (مع ملاحظات معمارية)** — جميع الأقسام فاعلة ومربوطة بالـAPI مع shimmer وpagination؛ ولكن يُلاحظ:
   - في [lib/screens/home.dart](lib/screens/home.dart#L528-L534): زر `top_sellers_ucf` (بأيقونة `top_sellers.png` والمشروط بـ`vendor_system.$`) يفتح `TopSellingProducts()` (منتجات) وليس `TopSellers()` (متاجر).
   - في [lib/screens/main.dart](lib/screens/main.dart#L46-L49): الضغط على تبويب `Profile` (فهرس `3`) ينفّذ `routes.push("/dashboard")` بدل عرض `_children[3]`.
   - `HomePresenter` مسجل عالميًا في `MultiProvider` دون استهلاكه داخل `Home`، كما أن [lib/ui_elements/product_card_black.dart](lib/ui_elements/product_card_black.dart) يتجاهل معامل `is_wholesale`.

---

#### Feature 4: شورتس وعروض الفيديو (Shgarde Shorts & Video Offers)
1. **الاسم:** شورتس وعروض الفيديو (Shgarde Shorts & Video Offers) *(ميزة مخصصة لـShgarde)*.
2. **الوصف:** شريط أفقي تفاعلي في الشاشة الرئيسية يعرض بطاقات عروض الفيديو القصيرة، وعند النقر على أي عرض أو على "عرض الكل" يفتح مشغّل/صفحة العروض في `ShortsScreen` مع إخفاء زر واتساب العائم تلقائيًا لمنع التداخل.
3. **الشاشات التابعة:** `ShortsScreen` (بالإضافة لقسم `ShgardeShortsSection` داخل `Home`).
4. **أهم الملفات والمسارات:** [lib/custom/shgarde_shorts_section.dart](lib/custom/shgarde_shorts_section.dart)، [lib/screens/shorts_screen.dart](lib/screens/shorts_screen.dart)، [lib/repositories/offers_repository.dart](lib/repositories/offers_repository.dart)، [lib/data_model/offer_short.dart](lib/data_model/offer_short.dart)، [lib/screens/common_webview_screen.dart](lib/screens/common_webview_screen.dart).
5. **المكونات والـWidgets:** `FutureBuilder`, `ListView.separated`, `CommonWebviewScreen`, `ShimmerHelper`, وبطاقة بديلة `_EmptyShortsCard` تفتح صفحة الويب `/offers` كخطة احتياطية عند فراغ الـAPI.
6. **إدارة الحالة:** محلية داخل `StatefulWidget` عبر `Future` مخزّن في `initState`.
7. **مصدر البيانات:** **API + WebView Fallback** (`GET /offers/shorts?page=1`، وعند الفشل أو الفراغ التوجيه إلى `https://shgarde.com/offers`).
8. **نقطة الوصول:** من قسم `ShgardeShortsSection` في `Home`، أو مباشرة عبر GoRouter على `/shorts` و`/offers` (مع معاملات `url` و`video=1`).
9. **الحالة الحالية:** **مكتملة** — مربوطة بالكامل بالـAPI وبالـGoRouter ومع معالجة حالات التحميل والفراغ والخطأ وإخفاء زر واتساب. *(ملاحظة طفيفة: النصوص العربية والإنجليزية في القسم مكتوبة مباشرة في الكود بناءً على `app_language_rtl.$` بدل `AppLocalizations`).*

---

#### Feature 5: تصفح الأقسام والماركات (Categories & Brands Browsing)
1. **الاسم:** تصفح الأقسام والماركات (Categories & Brands Browsing).
2. **الوصف:** استعراض شبكة الأقسام الرئيسية، الدخول لمنتجات القسم مع شريط أقسام فرعية قابل للتنقل وبحث داخل القسم، وكذلك عرض منتجات أي ماركة.
3. **الشاشات التابعة:** `CategoryList`، `CategoryProducts`، `BrandProducts`.
4. **أهم الملفات والمسارات:** [lib/screens/category_list_n_product/category_list.dart](lib/screens/category_list_n_product/category_list.dart)، [lib/screens/category_list_n_product/category_products.dart](lib/screens/category_list_n_product/category_products.dart)، [lib/screens/brand_products.dart](lib/screens/brand_products.dart)، [lib/custom/category_item_card_widget.dart](lib/custom/category_item_card_widget.dart)، [lib/repositories/category_repository.dart](lib/repositories/category_repository.dart)، [lib/repositories/brand_repository.dart](lib/repositories/brand_repository.dart).
5. **المكونات والـWidgets:** `GridView.builder` (`CategoryItemCardWidget`), `MasonryGridView.count` (`ProductCard`), `AnimatedCrossFade` (شريط البحث في `CategoryProducts`), `ShimmerHelper`, `RefreshIndicator`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState` و`FutureBuilder`).
7. **مصدر البيانات:** **API** (`/categories?parent_id=`, `/category/info/$slug`, `/products/category/$id`, `/products/brand/$slug`).
8. **نقطة الوصول:**
   - تبويب الأقسام (`1`) في `Main`، وأقسام `Home` المميزة، والبانرات، وبطاقات الماركات في `Filter` و`ProductDetails`.
   - GoRouter: `/categories`، `/category/:slug`، `/brand/:slug`.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - في [lib/screens/category_list_n_product/category_list.dart](lib/screens/category_list_n_product/category_list.dart#L123-L146): استدعاء الـFuture داخل `build()` مع غياب حالة الفراغ والخطأ؛ والمسار `/categories` في [lib/main.dart](lib/main.dart#L184-L186) لا يعرّف `:slug` ولا يمرر `is_base_category: true`.
   - في [lib/screens/category_list_n_product/category_products.dart](lib/screens/category_list_n_product/category_products.dart#L65-L73) و[lib/screens/brand_products.dart](lib/screens/brand_products.dart#L37-L45): الـPagination يستمر بزيادة `_page` دون حد أقصى أو منع التداخل؛ `CategoryProducts` يمسح الأقسام الفرعية عند الكتابة ولا يعيد جلبها؛ و`BrandProducts` يفتح لوحة المفاتيح تلقائيًا (`autofocus: true`) دون جلب اسم الماركة.

---

#### Feature 6: البحث والفلترة (Search & Filtering)
1. **الاسم:** البحث والفلترة (Search & Filtering).
2. **الوصف:** شاشة موحّدة للبحث في المنتجات أو البائعين أو الماركات مع اقتراحات فورية، فرز متعدد المعايير، وقائمة فلترة جانبية (نطاق السعر، القسم، الماركة).
3. **الشاشات التابعة:** `Filter`.
4. **أهم الملفات والمسارات:** [lib/screens/filter.dart](lib/screens/filter.dart)، [lib/repositories/search_repository.dart](lib/repositories/search_repository.dart)، [lib/repositories/product_repository.dart](lib/repositories/product_repository.dart)، [lib/repositories/brand_repository.dart](lib/repositories/brand_repository.dart)، [lib/repositories/shop_repository.dart](lib/repositories/shop_repository.dart).
5. **المكونات والـWidgets:** `TypeAheadField`, `DropdownButton<WhichFilter>`, `endDrawer` (حقول السعر + `CheckboxListTile` للأقسام والماركات), `AlertDialog` للفرز (`RadioListTile`), `MasonryGridView.count` (`ProductCard`), `GridView.builder` (`BrandSquareCard`, `ShopSquareCard`).
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`) + تسجيل حدث البحث في `AnalyticsTrackerService.logSearch`.
7. **مصدر البيانات:** **API** (`/get-search-suggestions`, `/products/search`, `/brands`, `/filter/brands`, `/filter/categories`, `/shops`).
8. **نقطة الوصول:** شريط البحث في `Home`، زر "الماركات" في `Home`، وGoRouter على `/brands` و`/sellers` *(رابط المتاجر من `Profile` معلق في الكود)*.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - في [lib/screens/filter.dart](lib/screens/filter.dart#L742-L815): `TypeAheadField` لا يمرّر `controller: _searchController`، كما أن `TextField` بلا `onSubmitted` وزر البحث معلق، ما يجعل البحث النصي الحر غير قابل للتنفيذ إلا باختيار اقتراح من القائمة.
   - مقارنة السعر `max.compareTo(min) < 0` نصية بدل رقمية ([lib/screens/filter.dart](lib/screens/filter.dart#L982))، رسالتا التحذير للفرز والفلترة معكوستان، وتطبيق الفلتر لا يغلق الـDrawer تلقائيًا.

---

#### Feature 7: العروض الترويجية والمجموعات الخاصة (Deals & Special Collections)
1. **الاسم:** العروض الترويجية والمجموعات الخاصة (Deals & Special Collections).
2. **الوصف:** تصفح قوائم التسويق الخاصة: قائمة عروض الفلاش مع عداد تنازلي ومنتجات كل عرض، عروض اليوم، المنتجات الأكثر مبيعًا، آخر المنتجات التي شاهدها المستخدم، ومنتجات الجملة.
3. **الشاشات التابعة:** `FlashDealList`، `FlashDealProducts`، `TodaysDealProducts`، `TopSellingProducts`، `LastViewProduct`، `WholesalesScreen`. *(ملف [lib/screens/inhouse_products.dart](lib/screens/inhouse_products.dart) غير مستخدم إطلاقًا).*
4. **أهم الملفات والمسارات:** [lib/screens/flash_deal/flash_deal_list.dart](lib/screens/flash_deal/flash_deal_list.dart)، [lib/screens/flash_deal/flash_deal_products.dart](lib/screens/flash_deal/flash_deal_products.dart)، [lib/screens/product/todays_deal_products.dart](lib/screens/product/todays_deal_products.dart)، [lib/screens/product/top_selling_products.dart](lib/screens/product/top_selling_products.dart)، [lib/screens/product/last_view_product.dart](lib/screens/product/last_view_product.dart)، [lib/screens/wholesales_screen.dart](lib/screens/wholesales_screen.dart)، [lib/repositories/flash_deal_repository.dart](lib/repositories/flash_deal_repository.dart).
5. **المكونات والـWidgets:** `CountdownTimer`, `CircularProgressIndicator`, `SliverMasonryGrid.count` (`ProductCardBlack`), `MasonryGridView.count` (`ProductCard`, `WholeSalesProductCard`), `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState` و`FutureBuilder`).
7. **مصدر البيانات:** **API** (`/flash-deals`, `/flash-deals/info/$slug`, `/flash-deal-products/$id`, `/products/todays-deal`, `/products/best-seller`, `/products/last-viewed`, `/wholesale/all-products`).
8. **نقطة الوصول:**
   - من `Home`: قائمة الاختصارات (`TodaysDealProducts` عند `isTodayDeal`، `FlashDealList` عند `isFlashDeal`، `TopSellingProducts` عند `vendor_system.$`)، وبانر الفلاش `FlashDealBanner` (`/flash-deal/:slug`).
   - من `Profile`: `TopSellingProducts` (دائمًا)، `WholesalesScreen` (مشروط بـ`whole_sale_addon_installed.$`)، `LastViewProduct` (مشروط بـ`last_viewed_product_status.$ && is_logged_in.$`).
   - GoRouter: `/flash-deals`، `/flash-deal/:slug`، `/todays-deal`.
9. **الحالة الحالية:** **جزئية** — `FlashDealProducts` مكتملة تقريبًا بـPagination سليم، لكن بقية الشاشات بها ثغرات واضحة:
   - [lib/screens/wholesales_screen.dart](lib/screens/wholesales_screen.dart#L110-L111): يعكس السعر الأصلي والسعر المخفض ويعرضهما بلا رمز عملة.
   - [lib/screens/flash_deal/flash_deal_list.dart](lib/screens/flash_deal/flash_deal_list.dart#L133-L143): تسريب `CountdownTimerController` داخل `itemBuilder`، وزر "Shop more" فارغ (`onTap: () {}`).
   - نصوص عربية/إنجليزية ثابتة غير معرّبة، وغياب السحب للتحديث في `FlashDealList` و`TodaysDealProducts` و`TopSellingProducts` و`WholesalesScreen`.

---

#### Feature 8: تفاصيل المنتج والتقييمات وفيديو الوصف (Product Details, Reviews & Video Preview)
1. **الاسم:** تفاصيل المنتج والتقييمات وفيديو الوصف (Product Details, Reviews & Video Preview).
2. **الوصف:** عرض معرض صور المنتج مع التكبير، الألوان والخيارات المتغيرة مع التحديث الفوري للسعر والمخزون، جدول أسعار الجملة، نقاط الولاء، معلومات الماركة والبائع ومراسلته، وصف HTML، مشاهدة فيديو المنتج، قراءة وكتابة التقييمات، المنتجات المشابهة، الإضافة للمفضلة، المشاركة، والإضافة للسلة أو الشراء الفوري.
3. **الشاشات التابعة:** `ProductDetails`، `ProductReviews`، `VideoDescriptionScreen`.
4. **أهم الملفات والمسارات:** [lib/screens/product/product_details.dart](lib/screens/product/product_details.dart)، [lib/screens/product/product_reviews.dart](lib/screens/product/product_reviews.dart)، [lib/screens/video_description_screen.dart](lib/screens/video_description_screen.dart)، [lib/screens/product/widgets/product_slider_image_widget.dart](lib/screens/product/widgets/product_slider_image_widget.dart)، [lib/screens/product/widgets/tappable_icon_widget.dart](lib/screens/product/widgets/tappable_icon_widget.dart)، [lib/repositories/review_repositories.dart](lib/repositories/review_repositories.dart).
5. **المكونات والـWidgets:** `SliverAppBar`, `ProductSliderImageWidget` (`CarouselSlider` + `PhotoView`), `WebViewWidget`, `RatingBar`, `ExpandableNotifier`, `QuantityInputField`, `MiniProductCard`, `TopSellingProductsCard`, `badges.Badge`, `Share.share`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`) + `Consumer<CartCounter>` + تتبع `AnalyticsTrackerService` (`logViewContent`, `logAddToCart`).
7. **مصدر البيانات:** **API + Local Storage** (`/products/$slug/$userId`, `/products/variant/price`, `/products/frequently-bought/$slug`, `/products/top-from-seller/$slug`, `/reviews/product/$id`, `/reviews/submit`, `WishListRepository`, `CartRepository`, `ChatRepository` + حفظ `temp_user_id` للضيف).
8. **نقطة الوصول:** جميع بطاقات المنتجات (`ProductCard`, `ProductCardBlack`, `MiniProductCard`, `TopSellingProductsCard`) + GoRouter `/product/:slug`.
9. **الحالة الحالية:** **مكتملة (مع ملاحظات تقنية)** — دورة الشراء والتفاعل الأساسية كاملة؛ الملاحظات: `dispose()` معلق في [lib/screens/product/product_details.dart](lib/screens/product/product_details.dart#L150-L158) مما يسرب Controllers/AnimationController، و[lib/screens/video_description_screen.dart](lib/screens/video_description_screen.dart) لا يعيد اتجاه الشاشة للعمودي داخل `dispose()`.

---

#### Feature 9: المنتجات الرقمية والتنزيلات (Digital Products & Downloads)
1. **الاسم:** المنتجات الرقمية والتنزيلات (Digital Products & Downloads).
2. **الوصف:** تصفح المنتجات الرقمية وعرض تفاصيلها وشرائها، والوصول لقائمة المشتريات الرقمية لتنزيل ملفاتها على الجهاز.
3. **الشاشات التابعة:** `DigitalProducts`، `DigitalProductDetails`، `PurchasedDigitalProducts`.
4. **أهم الملفات والمسارات:** [lib/screens/digital_product/digital_products.dart](lib/screens/digital_product/digital_products.dart)، [lib/screens/product/digital_product_details.dart](lib/screens/product/digital_product_details.dart)، [lib/screens/digital_product/purchased_digital_produts.dart](lib/screens/digital_product/purchased_digital_produts.dart)، [lib/ui_elements/purchased_digital_product_card.dart](lib/ui_elements/purchased_digital_product_card.dart).
5. **المكونات والـWidgets:** `MasonryGridView.count` (`DigitalProductCard`, `PurchasedDigitalProductCard`), `ProductSliderImageWidget`, `WebViewWidget`, `FlutterDownloader`, `url_launcher`.
6. **إدارة الحالة:** محلية (`setState`) + `CartCounter`.
7. **مصدر البيانات:** **API + File Download** (`/products/digital`, `/products/$slug/$userId`, `/digital/purchased-list`, `/purchased-products/download/$id`).
8. **نقطة الوصول:** من `Profile`: "جميع المنتجات الرقمية" (ظاهر دائمًا) و"التنزيلات" (للمسجلين فقط). لا توجد مسارات GoRouter.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - `FlutterDownloader.initialize()` غير مستدعاة في أي مكان في المشروع، ومسار الحفظ على Android ينقصه `/` ابتدائية (`"storage/emulated/0/Download/"`) ويعتمد على صلاحية `Permission.storage` القديمة، مما يعطّل التنزيل الفعلي.
   - أزرار البحث في `DigitalProducts` و`PurchasedDigitalProducts` فارغة (`onTap: () {}`)، و`DigitalProductDetails` تحتوي على `dispose()` معلق وشرط مصادقة مكسور (`is_logged_in == false` بدل `is_logged_in.$`).

---

#### Feature 10: سلة التسوق (Shopping Cart)
1. **الاسم:** سلة التسوق (Shopping Cart).
2. **الوصف:** عرض المنتجات المضافة للسلة مجمعة حسب البائع مع الإجمالي الفرعي والإجمالي العام، تعديل الكميات، حذف العناصر بتأكيد، إظهار حالة نفاد المخزون، والانتقال لمرحلة الشحن.
3. **الشاشات التابعة:** `Cart`.
4. **أهم الملفات والمسارات:** [lib/screens/checkout/cart.dart](lib/screens/checkout/cart.dart)، [lib/presenter/cart_provider.dart](lib/presenter/cart_provider.dart)، [lib/presenter/cart_counter.dart](lib/presenter/cart_counter.dart)، [lib/custom/cart_seller_item_list_widget.dart](lib/custom/cart_seller_item_list_widget.dart)، [lib/custom/cart_seller_item_card_widget.dart](lib/custom/cart_seller_item_card_widget.dart)، [lib/repositories/cart_repository.dart](lib/repositories/cart_repository.dart).
5. **المكونات والـWidgets:** `CustomScrollView`, `RefreshIndicator`, `CartSellerItemListWidget`, `CartSellerItemCardWidget`, `AlertDialog` للحذف، `Btn.basic`, `ShimmerHelper`.
6. **إدارة الحالة:** `CartProvider` + `CartCounter` (عبر `MultiProvider` و`Consumer`).
7. **مصدر البيانات:** **API + Local Storage** (`/carts`, `/cart-count`, `/carts/add`, `/carts/$id`, `/carts/process`؛ تستخدم `user_id.$` للمسجل أو `temp_user_id.$` للضيف).
8. **نقطة الوصول:** تبويب السلة (`2`) في `Main` (يحوّل لـ`Login` إذا كان الضيف غير مسموح)، أيقونة السلة في تفاصيل المنتج والمزادات، وGoRouter `/cart` (محمي بـ`AuthMiddleware`).
9. **الحالة الحالية:** **مكتملة** — جميع عمليات العرض والتعديل والحذف والتحقق من المخزون والتوجيه للشحن (مسجل أو ضيف) مربوطة وتعمل. *(ملاحظة: عبارة `'Out of Stock'` مكتوبة بالإنجليزية ثابتة في [lib/custom/cart_seller_item_card_widget.dart](lib/custom/cart_seller_item_card_widget.dart#L54)).*

---

#### Feature 11: إتمام الطلب والشحن والدفع (Checkout, Shipping, Guest Checkout & Payments)
1. **الاسم:** إتمام الطلب والشحن والدفع (Checkout, Shipping, Guest Checkout & Payments).
2. **الوصف:** مسار متكامل يبدأ باختيار عنوان التوصيل (للمسجل) أو إدخال بيانات وعنوان الضيف (`GuestCheckoutAddress`)، ثم تحديد طريقة التوصيل لكل بائع (توصيل منزلي / شركة شحن / نقطة استلام) وحساب تكلفة الشحن، ثم مراجعة ملخص الطلب وتطبيق/إزالة الكوبون واختيار بوابة الدفع (دفع إلكتروني WebView، المحفظة، الدفع عند الاستلام، أو التحويل/الدفع اليدوي برفع إيصال).
3. **الشاشات التابعة:**
   - الأساسية: `SelectAddress`، `GuestCheckoutAddress`، `ShippingInfo`، `Checkout`.
   - بوابات الدفع المربوطة فعليًا في [lib/screens/checkout/checkout.dart](lib/screens/checkout/checkout.dart) (17 شاشة): `MyFatooraScreen`, `OfflineScreen`, `StripeScreen`, `PaypalScreen`, `BkashScreen`, `AmarpayScreen`, `RazorpayScreen`, `PaystackScreen`, `IyzicoScreen`, `CybersourceScreen`, `NagadScreen`, `SslCommerzScreen`, `FlutterwaveScreen`, `PaytmScreen`, `KhaltiScreen`, `OnlinePay` (Instamojo), `PayfastScreen`.
   - *(معلق/غير مستخدم: `PhonePeScreen` مستورد لكن فرع التنقل له معلق؛ وملفات `old_guest.dart`, `complet_guest.dart`, `bkash_screen_copy.dart`, `gpo_screen.dart`, `proxypay_screen.dart`, `phonepay_screen.dart`, `phonePe_provider.dart`, `cybersource_with_card.dart`, `daraz_webview.dart` غير مستخدمة).*
4. **أهم الملفات والمسارات:** [lib/screens/checkout/select_address.dart](lib/screens/checkout/select_address.dart)، [lib/presenter/select_address_provider.dart](lib/presenter/select_address_provider.dart)، [lib/screens/guest_checkout_pages/guest_checkout_address.dart](lib/screens/guest_checkout_pages/guest_checkout_address.dart)، [lib/screens/checkout/shipping_info.dart](lib/screens/checkout/shipping_info.dart)، [lib/screens/checkout/checkout.dart](lib/screens/checkout/checkout.dart)، [lib/screens/payment_method_screen/my_fatoora_screen.dart](lib/screens/payment_method_screen/my_fatoora_screen.dart)، [lib/screens/payment_method_screen/offline_screen.dart](lib/screens/payment_method_screen/offline_screen.dart)، [lib/repositories/payment_repository.dart](lib/repositories/payment_repository.dart)، [lib/repositories/shipping_repository.dart](lib/repositories/shipping_repository.dart)، [lib/repositories/guest_checkout_repository.dart](lib/repositories/guest_checkout_repository.dart)، [lib/repositories/offline_payment_repository.dart](lib/repositories/offline_payment_repository.dart).
5. **المكونات والـWidgets:** `TypeAheadField` (الدولة/المحافظة/المدينة)، `WebViewWidget`، `HtmlContentWebview`، `ImagePicker`، `AlertDialog` لتفاصيل الفاتورة، `ShimmerHelper`, `Loading`.
6. **إدارة الحالة:** `SelectAddressProvider` (`ChangeNotifierProvider` يُنشأ محليًا داخل `SelectAddress` رغم تسجيله أيضًا في `MultiProvider`)، وحالة محلية `setState()` في `GuestCheckoutAddress`, `ShippingInfo`, `Checkout`, وبوابات الدفع؛ مع تتبع `AnalyticsTrackerService` (`logInitiateCheckout`, `logAddPaymentInfo`, `logPurchase`).
7. **مصدر البيانات:** **API + Local Storage** (`/update-address-in-cart`, `/delivery-info`, `/shipping_cost`, `/cart-summary`, `/payment-types`, `/order/store`, `/payments/pay/cod`, `/payments/pay/wallet`, `/payments/pay/manual`, `/guest-customer-info-check`, `/guest-user-account-create`, `/coupon-apply`, `/coupon-remove`, `/file/image-upload`, وبوابات الدفع مثل `/myfatoorah/initiate` + حفظ `guestEmail.$` وبيانات الحساب عند إنشاء حساب الضيف).
8. **نقطة الوصول:** من زر "المتابعة للشحن" في `Cart`، كما تُعاد استخدام `Checkout` في شحن المحفظة (`Wallet`)، شراء الباقات (`UpdatePackage`)، وإعادة الدفع/الدفع اليدوي من `OrderDetails`.
9. **الحالة الحالية:** **جزئية** — التدفق الأساسي (`Cart → Address/Guest → ShippingInfo → Checkout → Payment`) مربوط ومكتمل وظيفيًا، لكن وُجدت ملاحظات مهمة:
   - في [lib/screens/checkout/checkout.dart](lib/screens/checkout/checkout.dart#L350-L473): تكرار فرع `bkash` مرتين، وتعطيل `phonepe` بالتعليق، ووجود 7 ملفات بوابات دفع وملفَّي guest checkout ميتة.
   - في [lib/screens/payment_method_screen/offline_screen.dart](lib/screens/payment_method_screen/offline_screen.dart#L231): شرط `if (is_logged_in == false)` يقارن كائن `SharedValue` بدل `is_logged_in.$`.

---

#### Feature 12: إدارة الطلبات والاسترجاع (Orders & Refund Requests)
1. **الاسم:** إدارة الطلبات والاسترجاع (Orders & Refund Requests).
2. **الوصف:** استعراض سجل الطلبات مع الفلترة حسب حالة الدفع وحالة التوصيل، فتح تفاصيل الطلب والخط الزمني للحالة، إلغاء الطلب، إعادة الطلب، إعادة الدفع، تنزيل الفاتورة، وطلب ومتابعة استرجاع المنتجات.
3. **الشاشات التابعة:** `OrderList`، `OrderDetails`، `RefundRequest`.
4. **أهم الملفات والمسارات:** [lib/screens/orders/order_list.dart](lib/screens/orders/order_list.dart)، [lib/screens/orders/order_details.dart](lib/screens/orders/order_details.dart)، [lib/screens/refund_request.dart](lib/screens/refund_request.dart)، [lib/repositories/order_repository.dart](lib/repositories/order_repository.dart)، [lib/repositories/refund_request_repository.dart](lib/repositories/refund_request_repository.dart).
5. **المكونات والـWidgets:** `DropdownButton`, `TimelineTile`, `ConfirmDialog`, `InfoDialog`, `AlertDialog`, `FlutterDownloader`, `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/purchase-history`, `/purchase-history-details/$id`, `/purchase-history-items/$id`, `/re-order/$id`, `/order/cancel/$id`, `/invoice/download/$id`, `/refund-request/get-list`, `/refund-request/send`).
8. **نقطة الوصول:**
   - `OrderList`: من شبكة `Profile` (للمسجلين)، وبعد إتمام الدفع من `Checkout`/بوابات الدفع، وGoRouter `/purchase_history`.
   - `OrderDetails`: من `OrderList`، من `AuctionPurchaseHistory`، من الإشعارات (`NotificationListCard` و`PushNotificationService`)، من `OfflineScreen`، وGoRouter `/purchase_history/details/:id`.
   - `RefundRequest`: من شبكة `Profile` (مشروط بـ`refund_addon_installed.$ && is_logged_in.$`) ومن `OrderDetails`.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - تنزيل الفاتورة في [lib/screens/orders/order_details.dart](lib/screens/orders/order_details.dart#L96-L135) معطل لعدم استدعاء `FlutterDownloader.initialize()` ومسار Android غير صالح؛ و`dispose()` فارغة مما يسرّب `ReceivePort` والـControllers.
   - منطق الشيمر لعناصر الطلب معكوس (`order_details.dart:673-688`)، وأيقونة حالة الدفع تعرض `Icons.check` للمدفوع وغير المدفوع (`order_list.dart:569` و`order_details.dart:1680`)، ومعادلة استخراج مبلغ إعادة الدفع هشة مع رموز العملات.

---

#### Feature 13: قائمة المفضلة (Wishlist)
1. **الاسم:** قائمة المفضلة (Wishlist).
2. **الوصف:** عرض المنتجات التي أضافها المستخدم إلى المفضلة للوصول إليها لاحقًا (مع الإضافة/الإزالة من داخل شاشة تفاصيل المنتج).
3. **الشاشات التابعة:** `Wishlist`.
4. **أهم الملفات والمسارات:** [lib/screens/wishlist/wishlist.dart](lib/screens/wishlist/wishlist.dart)، [lib/screens/wishlist/widgets/wishlist_grid_view.dart](lib/screens/wishlist/widgets/wishlist_grid_view.dart)، [lib/repositories/wishlist_repository.dart](lib/repositories/wishlist_repository.dart)، ونماذج `lib/screens/wishlist/models/*`. *(ملاحظة: الملفات `home_banner_three.dart`, `home_banner_four.dart`, `search_widget.dart` الموجودة داخل مجلد `wishlist/widgets/` غير مستخدمة).*
5. **المكونات والـWidgets:** `WishListGridView` (`MasonryGridView.count` + `ProductCard`), `RefreshIndicator`, `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/wishlists` في الشاشة، و`/wishlists-check-product`, `/wishlists-add-product`, `/wishlists-remove-product` في تفاصيل المنتج).
8. **نقطة الوصول:** من شبكة `Profile` (للمسجلين فقط). لا يوجد مسار GoRouter.
9. **الحالة الحالية:** **جزئية** — الإضافة والإزالة تعملان من `ProductDetails`، ولكن داخل شاشة [lib/screens/wishlist/wishlist.dart](lib/screens/wishlist/wishlist.dart#L56-L68) تم تعليق دالة الحذف `_onPressRemove()` واستبدال البطاقة بـ`ProductCard` بدون زر إزالة، كما أن [lib/screens/wishlist/widgets/wishlist_grid_view.dart](lib/screens/wishlist/widgets/wishlist_grid_view.dart#L33-L34) يمرّر خصمًا صفريًا دائمًا.

---

#### Feature 14: العناوين وتحديد الموقع على الخريطة (Addresses & Map Location)
1. **الاسم:** العناوين وتحديد الموقع على الخريطة (Addresses & Map Location).
2. **الوصف:** إدارة دفتر عناوين الشحن (إضافة، تعديل، حذف، تعيين كعنوان افتراضي) واختيار الإحداثيات الجغرافية على خرائط Google.
3. **الشاشات التابعة:** `Address`، `MapLocation`.
4. **أهم الملفات والمسارات:** [lib/screens/address.dart](lib/screens/address.dart)، [lib/screens/map_location.dart](lib/screens/map_location.dart)، [lib/repositories/address_repository.dart](lib/repositories/address_repository.dart)، [lib/other_config.dart](lib/other_config.dart).
5. **المكونات والـWidgets:** `ListView.separated`, `PopupMenuButton`, `AlertDialog`, `TypeAheadField` (الدولة/المحافظة/المدينة), `PlacePicker` (`google_maps_place_picker_mb`), `GoogleMap` (`assets/map_style.json`), `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API + Google Maps** (`/user/shipping/address`, `/user/shipping/create`, `/user/shipping/update`, `/user/shipping/update-location`, `/user/shipping/make_default`, `/user/shipping/delete/$id`, `/countries`, `/states-by-country`, `/cities-by-state`).
8. **نقطة الوصول:** من شاشة `Settings` (والمتاحة للمسجلين فقط من `Profile`)، ومن رابط إضافة/تعديل العنوان داخل `SelectAddress` أثناء إتمام الطلب.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - `OtherConfig.GOOGLE_MAP_API_KEY` فارغ (`""`) في [lib/other_config.dart](lib/other_config.dart#L4) ومفتاح Android فارغ في Manifest، ما يعطّل `PlacePicker` والخرائط على Android (بينما iOS لديه مفتاح في `AppDelegate.swift`).
   - [lib/screens/map_location.dart](lib/screens/map_location.dart#L31-L84): يستخدم إحداثيات لندن الافتراضية ولا يغلق الشاشة (`Navigator.pop`) بعد الحفظ.
   - [lib/screens/address.dart](lib/screens/address.dart#L477): زر إضافة عنوان يعرض نص `no_address_is_added` حتى مع وجود عناوين، وشرط `is_logged_in == false` (L1280) مكسور، و6 `TextEditingController`s غير محرَّرة في `dispose()`.

---

#### Feature 15: الملف الشخصي والإعدادات (Profile Hub, Edit Profile, Language, Currency & Account Deletion)
1. **الاسم:** الملف الشخصي والإعدادات (Profile Hub & App Settings).
2. **الوصف:** لوحة الحساب المركزية (عرض عدادات السلة والمفضلة والطلبات وروابط جميع الوحدات وتسجيل الخروج)، وشاشة الإعدادات لتعديل الملف الشخصي (الاسم/الهاتف/الصورة/كلمة المرور)، تغيير اللغة (عربي/إنجليزي)، تغيير العملة، وحذف الحساب نهائيًا.
3. **الشاشات التابعة:** `Profile`، `Settings`، `ProfileEdit`، `ChangeLanguage`، `CurrencyChange`.
4. **أهم الملفات والمسارات:** [lib/screens/profile.dart](lib/screens/profile.dart) *(الكود الفاعل يبدأ من السطر 2744 بعد ~2,743 سطرًا معلقًا)*، [lib/screens/settings.dart](lib/screens/settings.dart)، [lib/screens/profile_edit.dart](lib/screens/profile_edit.dart)، [lib/screens/change_language.dart](lib/screens/change_language.dart)، [lib/screens/currency_change.dart](lib/screens/currency_change.dart)، [lib/repositories/profile_repository.dart](lib/repositories/profile_repository.dart)، [lib/repositories/currency_repository.dart](lib/repositories/currency_repository.dart)، [lib/providers/locale_provider.dart](lib/providers/locale_provider.dart)، [lib/presenter/currency_presenter.dart](lib/presenter/currency_presenter.dart). *(ملف [lib/repositories/language_repository.dart](lib/repositories/language_repository.dart) غير مستخدم).*
5. **المكونات والـWidgets:** `CustomScrollView`, `GridView` أفقي للخدمات, `badges.Badge` (لعداد الإشعارات), `ImagePicker`, `AlertDialog`, `AnimatedContainer`.
6. **إدارة الحالة:** `LocaleProvider`, `CurrencyPresenter`, `UnReadNotificationCounter` + حالة محلية `setState()`.
7. **مصدر البيانات:** **API + Local Storage** (`/profile/counters`, `/profile/update`, `/profile/update-image`, `/auth/account-deletion`, `/currencies` + تخزين محلي للغة `app_language`/`app_mobile_language`/`app_language_rtl` والعملة `system_currency`).
8. **نقطة الوصول:**
   - `Profile`: التبويب `3` في `Main` عبر `routes.push("/dashboard")` (GoRouter `/dashboard`).
   - `Settings`: أيقونة الترس في أعلى `Profile` (**تظهر فقط عند `is_logged_in.$ == true`**)، ومنها `ChangeLanguage`, `CurrencyChange`, `ProfileEdit`, `Address`, وحذف الحساب.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - في [lib/screens/profile.dart](lib/screens/profile.dart#L2986-L3000) و[L4013-L4022](lib/screens/profile.dart#L4013-L4022): تم إزالة استدعاء `buildHorizontalSettings()` من جسم الشاشة ونقل خيارات اللغة والعملة إلى `Settings` المحجوبة عن الزوار (`is_logged_in.$`)؛ أي أن **المستخدم غير المسجل لا يستطيع تغيير اللغة أو العملة**.
   - في [lib/presenter/currency_presenter.dart](lib/presenter/currency_presenter.dart#L17-L34): يتم الكتابة فوق العملة المختارة وإعادتها لافتراضي السيرفر عند كل تشغيل أو تحديث.
   - في [lib/screens/change_language.dart](lib/screens/change_language.dart#L52-L87): اللغتان ثابتتان يدويًا، وعنوان الـAppBar يعرض رموز Debug؛ وفي `ProfileEdit`: التغييرات لا تستدعي `.save()`، و`_onPageRefresh` فارغة؛ وفي `Profile`: تسجيل الخروج يمسح البيانات محليًا دون استدعاء `/auth/logout`.

---

#### Feature 16: المحفظة ونقاط الولاء (Wallet & Club Points)
1. **الاسم:** المحفظة ونقاط الولاء (Wallet & Club Points).
2. **الوصف:** متابعة رصيد المحفظة وسجل المعاملات وإعادة شحنها عبر بوابات الدفع أو الدفع اليدوي، بالإضافة لمتابعة نقاط الولاء المكتسبة من المشتريات وتحويلها إلى رصيد في المحفظة.
3. **الشاشات التابعة:** `Wallet`، `Clubpoint`.
4. **أهم الملفات والمسارات:** [lib/screens/wallet.dart](lib/screens/wallet.dart)، [lib/screens/club_point.dart](lib/screens/club_point.dart)، [lib/repositories/wallet_repository.dart](lib/repositories/wallet_repository.dart)، [lib/repositories/offline_wallet_recharge_repository.dart](lib/repositories/offline_wallet_recharge_repository.dart)، [lib/repositories/clubpoint_repository.dart](lib/repositories/clubpoint_repository.dart).
5. **المكونات والـWidgets:** `ListView.builder`/`separated`, `AlertDialog` لشحن المحفظة مع `RegExInputFormatter`, `SnackBar`, `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/wallet/balance`, `/wallet/history`, `/wallet/offline-recharge`, `/clubpoint/get-list`, `/clubpoint/convert-into-wallet`).
8. **نقطة الوصول:** من شبكة `Profile`: `Wallet` (مشروط بـ`wallet_system_status.$ && is_logged_in.$`) و`Clubpoint` (مشروط بـ`club_point_addon_installed.$ && is_logged_in.$`)؛ وكذلك من `Clubpoint` و`OfflineScreen` إلى `Wallet`.
9. **الحالة الحالية:** **جزئية** — في [lib/screens/wallet.dart](lib/screens/wallet.dart#L48-L245) لا يتم ربط `_mainScrollController` بأي عنصر تمرير (الـPagination معطّل تمامًا)، و`RefreshIndicator` يغلّف `Stack`، ولا يُرفض شحن مبلغ `0`؛ وفي `Clubpoint` هناك خطأ طفيف في تحديث لون حالة التحويل فورًا وعدم تقييد الـPagination.

---

#### Feature 17: الكوبونات (Coupons)
1. **الاسم:** الكوبونات (Coupons).
2. **الوصف:** عرض قائمة الكوبونات المتاحة مع الحد الأدنى والخصم وتاريخ الصلاحية، نسخ رمز الكوبون إلى الحافظة، وتصفح المنتجات التي ينطبق عليها الكوبون.
3. **الشاشات التابعة:** `Coupons`، `CouponProducts`.
4. **أهم الملفات والمسارات:** [lib/screens/coupon/coupons.dart](lib/screens/coupon/coupons.dart)، [lib/screens/coupon/coupon_products.dart](lib/screens/coupon/coupon_products.dart)، [lib/repositories/coupon_repository.dart](lib/repositories/coupon_repository.dart)، [lib/custom/my_separator.dart](lib/custom/my_separator.dart).
5. **المكونات والـWidgets:** `ListView.separated`, `MySeparator`, `FutureBuilder`, `Clipboard.setData`, `MasonryGridView.count` (`ProductCard`), `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/coupon-list`, `/coupon-products/$id` — وتطبيق/إزالة الكوبون يتم في `Checkout`).
8. **نقطة الوصول:** من قائمة `Profile` السفلية (ظاهرة دائمًا)، أو عبر GoRouter `/coupons`.
9. **الحالة الحالية:** **جزئية** — تعمل ولكن [lib/screens/coupon/coupons.dart](lib/screens/coupon/coupons.dart#L244-L247) يطلق استدعاء API للمنتجات داخل `FutureBuilder` في `build()` لكل بطاقة مع كل إعادة بناء (N+1)، مع وجود نصوص عربية عامية ثابتة غير معرّبة في كلتا الشاشتين وغياب التحديث والـPagination في `CouponProducts`.

---

#### Feature 18: المتاجر والمتاجر المتابَعة (Sellers / Shops & Followed Sellers)
1. **الاسم:** المتاجر والمتاجر المتابَعة (Sellers / Shops & Followed Sellers).
2. **الوصف:** عرض واجهة متجر البائع (الشعار، التقييم، سلايدر المتجر، زر المتابعة، وتبويبات: الرئيسية / الأكثر مبيعًا / كل المنتجات)، وإدارة قائمة المتاجر التي يتابعها المستخدم.
3. **الشاشات التابعة:** `SellerDetails`، `FollowedSellers`. *(ملف [lib/screens/top_sellers.dart](lib/screens/top_sellers.dart) غير مستخدم إطلاقًا).*
4. **أهم الملفات والمسارات:** [lib/screens/seller_details.dart](lib/screens/seller_details.dart)، [lib/screens/followed_sellers.dart](lib/screens/followed_sellers.dart)، [lib/repositories/shop_repository.dart](lib/repositories/shop_repository.dart)، [lib/ui_elements/shop_square_card.dart](lib/ui_elements/shop_square_card.dart).
5. **المكونات والـWidgets:** `CarouselSlider`, `RatingBar`, `MasonryGridView.count` (`FeaturedProductCard`), `GridView.builder`, `RefreshIndicator`, `ShimmerHelper`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/shops/details/$slug`, `/shops/products/{top,new,featured}/$id`, `/products/seller/$id`, `/followed-seller/{check,store,remove}/$id`, `/followed-seller`).
8. **نقطة الوصول:**
   - `SellerDetails`: من بطاقة المتجر في `Filter` و`FollowedSellers`، من صف البائع في `ProductDetails`/`DigitalProductDetails`/`AuctionProductsDetails`، وGoRouter `/shop/:slug`.
   - `FollowedSellers`: من `Profile` (مشروط بـ`is_logged_in.$ && vendor_system.$`)، وGoRouter `/followed-seller`.
9. **الحالة الحالية:** **جزئية** — في [lib/screens/seller_details.dart](lib/screens/seller_details.dart#L169-L179) تنقص `setState()` بعد جلب الأكثر مبيعًا والمميزة، وزر المتابعة لا يستجيب إذا كان `SystemConfig.systemUser == null`؛ وفي [lib/screens/followed_sellers.dart](lib/screens/followed_sellers.dart#L67-L115) الـPagination معطل لربط `_scrollController` بقائمة `NeverScrollableScrollPhysics` مع شرط معكوس.

---

#### Feature 19: المحادثات والتواصل المباشر (Seller Chat & WhatsApp Support)
1. **الاسم:** المحادثات والتواصل المباشر (Seller Chat & WhatsApp Support).
2. **الوصف:** شقّان للتواصل: (أ) نظام محادثات داخلي بين العميل والبائعين داخل التطبيق، و(ب) زر واتساب عائم دائم للتواصل الفوري مع خدمة عملاء شقردي عبر تطبيق واتساب الخارجي.
3. **الشاشات التابعة:** `MessengerList`، `Chat` (+ المكوّن العائم `WhatsAppFloatingButton` في `MyApp`).
4. **أهم الملفات والمسارات:** [lib/screens/chat/messenger_list.dart](lib/screens/chat/messenger_list.dart)، [lib/screens/chat/chat.dart](lib/screens/chat/chat.dart)، [lib/repositories/chat_repository.dart](lib/repositories/chat_repository.dart)، [lib/custom/whatsapp_floating_button.dart](lib/custom/whatsapp_floating_button.dart).
5. **المكونات والـWidgets:** `ListView.builder` (معكوسة في المحادثة)، `TextField`, `FloatingActionButton`, `RefreshIndicator`, `Shimmer`, `FaIcon(FontAwesomeIcons.whatsapp)`, `url_launcher`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState` مع Polling كل 5 ثوانٍ في `Chat`) + تسجيل حدث `AnalyticsTrackerService.logContact` في زر واتساب.
7. **مصدر البيانات:** **API + External App** (`/chat/conversations`, `/chat/messages/$id`, `/chat/insert-message`, `/chat/get-new-messages/$id/$lastId`, `/chat/create-conversation`، ورابط `https://wa.me/96566907790`).
8. **نقطة الوصول:**
   - `MessengerList`: من شبكة `Profile` (مشروط بـ`conversation_system_status.$ && is_logged_in.$`).
   - `Chat`: من `MessengerList` أو من زر "راسل البائع" في `ProductDetails` / `DigitalProductDetails` / `AuctionProductsDetails`.
   - `WhatsAppFloatingButton`: مضاف عالميًا في [lib/main.dart](lib/main.dart#L326) فوق جميع الشاشات عدا `/users/login`, `/users/registration`, `/shorts`, `/offers`.
9. **الحالة الحالية:** **جزئية** — زر واتساب مكتمل؛ أما الدردشة الداخلية [lib/screens/chat/chat.dart](lib/screens/chat/chat.dart#L67-L132) فبها مشاكل حرجة: زر الإرسال يبقى معطلًا أثناء الكتابة لغياب `onChanged`/`setState`، وحلقة `Future.delayed(5s)` لا تتوقف أبدًا بعد الخروج من الشاشة لعدم وجود `dispose()` أو فحص `mounted`، وتنهار المحادثة الفارغة (`RangeError` على `_list[0]`).

---

#### Feature 20: الإشعارات داخل التطبيق (In-App Notifications)
1. **الاسم:** الإشعارات داخل التطبيق (In-App Notifications).
2. **الوصف:** عرض إشعارات المستخدم (إشعارات الطلبات أو الروابط المخصصة بأشكال عرض متعددة)، مع عداد غير المقروءة، والتحديد الفردي أو الجماعي لحذف الإشعارات.
3. **الشاشات التابعة:** `NotificationList`.
4. **أهم الملفات والمسارات:** [lib/screens/notification/notification_list.dart](lib/screens/notification/notification_list.dart)، [lib/screens/notification/widgets/notification_card.dart](lib/screens/notification/widgets/notification_card.dart)، [lib/screens/notification/widgets/image_show.dart](lib/screens/notification/widgets/image_show.dart)، [lib/repositories/notification_repository.dart](lib/repositories/notification_repository.dart)، [lib/presenter/unRead_notification_counter.dart](lib/presenter/unRead_notification_counter.dart)، ونماذج `lib/screens/notification/models/*`.
5. **المكونات والـWidgets:** `ListView.separated`, `NotificationListCard`, `ImageShow` (يدعم أنماط `only_text`/`design_1`/`design_2`/`design_3` حسب `notificationShowType.$`), `CheckboxListTile`, `PopupMenuButton`.
6. **إدارة الحالة:** `UnReadNotificationCounter` (`ChangeNotifierProvider`) للعداد، وحالة محلية `setState()` للقائمة.
7. **مصدر البيانات:** **API** (`/all-notification`, `/unread-notifications`, `/notifications/bulk-delete`). *(تعمل بالتكامل مع الخدمة التقنية [PushNotificationService](lib/services/push_notification_service.dart)).*
8. **نقطة الوصول:** من شبكة `Profile` (للمسجلين فقط). لا يوجد مسار GoRouter.
9. **الحالة الحالية:** **جزئية** — لا يوجد Pull-to-refresh أو Pagination، وتحديد الكل يكرر المعرّفات المحددة مسبقًا، وتمرير `notificationIds` للـAPI يتحول لنص `"$notificationIds"` بدل مصفوفة JSON، وتوجيه الروابط المخصصة في [lib/screens/notification/widgets/notification_card.dart](lib/screens/notification/widgets/notification_card.dart#L48-L49) غير محمي ضد الروابط الفارغة أو الخارجية.

---

#### Feature 21: الإعلانات المبوبة وباقات العملاء ورفع الملفات (Classified Ads, Packages & File Uploads)
1. **الاسم:** الإعلانات المبوبة وباقات العملاء ورفع الملفات (Classified Ads, Customer Packages & File Uploads).
2. **الوصف:** سوق الإعلانات المبوبة بين المستخدمين: تصفح جميع الإعلانات وتفاصيلها والتواصل مع المعلن، إدارة "إعلاناتي" (إضافة/تعديل/حذف/تغيير الحالة)، الاشتراك بباقات النشر المجانية أو المدفوعة، ومدير رفع واختيار الملفات والصور.
3. **الشاشات التابعة:** `ClassifiedAds`، `MyClassifiedAds`، `ClassifiedAdsDetails`، `ClassifiedProductAdd`، `ClassifiedProductEdit`، `UpdatePackage`، `UploadFile`.
4. **أهم الملفات والمسارات:** مجلد `lib/screens/classified_ads/*` ([classified_ads.dart](lib/screens/classified_ads/classified_ads.dart)، [my_classified_ads.dart](lib/screens/classified_ads/my_classified_ads.dart)، [classified_product_details.dart](lib/screens/classified_ads/classified_product_details.dart)، [classified_product_add.dart](lib/screens/classified_ads/classified_product_add.dart)، [classified_product_edit.dart](lib/screens/classified_ads/classified_product_edit.dart))، [lib/screens/package/packages.dart](lib/screens/package/packages.dart)، [lib/screens/uploads/upload_file.dart](lib/screens/uploads/upload_file.dart)، [lib/repositories/classified_product_repository.dart](lib/repositories/classified_product_repository.dart)، [lib/repositories/customer_package_repository.dart](lib/repositories/customer_package_repository.dart)، [lib/repositories/upload_repository.dart](lib/repositories/upload_repository.dart).
5. **المكونات والـWidgets:** `ClassifiedAdsCard`, `ClassifiedMiniProductCard`, `FlutterSummernote` ([lib/custom/aiz_summer_note.dart](lib/custom/aiz_summer_note.dart)), `FilePicker`, `CarouselSlider`, `PhotoView`, `Html`, `MyWidget`.
6. **إدارة الحالة:** جميع الشاشات تستخدم `setState()` محليًا فقط — بينما `MyClassifiedProvider` ([lib/screens/classified_ads/classified_provider.dart](lib/screens/classified_ads/classified_provider.dart)) المسجل عالميًا في `MultiProvider` **غير مستخدم إطلاقًا**.
7. **مصدر البيانات:** **API** (`/classified/all`, `/classified/own-products`, `/classified/product-details/$slug`, `/classified/related-products/$slug`, `/classified/store`, `/classified/update/$id`, `/classified/delete/$id`, `/classified/change-status/$id`, `/customer-packages`, `/free/packages-payment`, `/offline/packages-payment`, `/file/upload`, `/file/all`, `/file/delete/$id`).
8. **نقطة الوصول:**
   - من `Profile`: "إعلاناتي المبوبة" و"كل الإعلانات المبوبة" (مشروط بـ`classified_product_status.$`)، و"رفع ملف" (للمسجلين مع نافذة إذن مسبقة).
   - `UpdatePackage`: من بانر `MyClassifiedAds` ومن `OfflineScreen`.
   - GoRouter: `/customer_products`, `/customer-products`, `/customer-product/:slug`, `/customer-packages` *(غير محمية بـ`AuthMiddleware`)*.
9. **الحالة الحالية:** **جزئية** — الأدلة من الكود:
   - [lib/screens/classified_ads/classified_product_edit.dart](lib/screens/classified_ads/classified_product_edit.dart#L66-L70) لا يجلب بيانات الإعلان الحالي أبدًا فتبدأ جميع الحقول فارغة، وتضاعف قائمة نوع الفيديو في `didChangeDependencies`.
   - تناقض اسم المفتاح بين الإضافة (`"conditon"`) والتعديل (`"condition"`)، وتشغيل التحقق قبل قراءة محتوى محرر Summernote، واحتمال تعطل `TypeError` عند الرجوع من `UploadFile` بدون اختيار.
   - في [lib/screens/uploads/upload_file.dart](lib/screens/uploads/upload_file.dart#L107-L112): شرط الـPagination معكوس (`currentPage >= lastPage!`)؛ وفي [lib/screens/classified_ads/classified_product_details.dart](lib/screens/classified_ads/classified_product_details.dart#L1018): الإعلانات المشابهة تمرر `widget.slug` بدل رابط الإعلان المشابه، وزر نسخ الرابط غير منفذ (`// todo`).

---

#### Feature 22: المزادات (Auctions)
1. **الاسم:** المزادات (Auctions).
2. **الوصف:** تصفح منتجات المزادات الجارية، عرض تفاصيل المزاد والعداد التنازلي وتقديم مزايدة جديدة، متابعة المنتجات التي زايد عليها المستخدم وإضافتها للسلة عند الفوز، وسجل مشتريات المزادات.
3. **الشاشات التابعة:** `AuctionProducts`، `AuctionProductsDetails`، `AuctionBiddedProducts`، `AuctionPurchaseHistory`.
4. **أهم الملفات والمسارات:** [lib/screens/auction/auction_products.dart](lib/screens/auction/auction_products.dart)، [lib/screens/auction/auction_products_details.dart](lib/screens/auction/auction_products_details.dart)، [lib/screens/auction/auction_bidded_products.dart](lib/screens/auction/auction_bidded_products.dart)، [lib/screens/auction/auction_purchase_history.dart](lib/screens/auction/auction_purchase_history.dart)، [lib/repositories/auction_products_repository.dart](lib/repositories/auction_products_repository.dart).
5. **المكونات والـWidgets:** `MasonryGridView.count` (`ProductCard`), `SliverAppBar`, `CarouselSlider`, `PhotoView`, `CountdownTimer`, `Expandable`/`Html`, `DropdownButton`, `MyWidget.customCardView`.
6. **إدارة الحالة:** محلية (`StatefulWidget` + `setState`).
7. **مصدر البيانات:** **API** (`/auction/products`, `/auction/products/$slug`, `/auction/place-bid`, `/auction/bided-products`, `/auction/purchase-history` + `CartRepository` و`ChatRepository`).
8. **نقطة الوصول:**
   - من قسم المزادات القابل للتوسيع في `Profile` (مشروط بـ`auction_addon_installed.$`، والعنصران الفرعيان بـ`is_logged_in.$`).
   - من `ProductCard` / `ProductCardBlack` عند `identifier == 'auction'`.
   - GoRouter: `/auction-products`, `/auction-product/:slug`, `/auction_product_bids` (`AuthMiddleware`), `/auction/purchase_history` (`AuthMiddleware`).
9. **الحالة الحالية:** **جزئية** — زر البحث في `AuctionProducts` فارغ، وفي `AuctionProductsDetails` دالة `dispose()` معلقة، و`buildMainPriceRow()` فارغة، والعداد التنازلي ينهار عند انتهاء المزاد (`time!`)، وشرط المحادثة مكسور (`is_logged_in == false`)، وفي `AuctionBiddedProducts` المتغير `mWidht` يبقى `0.0`.

---

#### Feature 23: المدونة (Blog)
1. **الاسم:** المدونة (Blog).
2. **الوصف:** عرض قائمة مقالات المدونة وقراءة محتوى المقال الكامل بصيغة HTML.
3. **الشاشات التابعة:** `BlogListScreen`، `BlogDetailsScreen`.
4. **أهم الملفات والمسارات:** [lib/screens/blog_list_screen.dart](lib/screens/blog_list_screen.dart)، [lib/screens/blog_detail_screen.dart](lib/screens/blog_detail_screen.dart)، [lib/providers/blog_provider.dart](lib/providers/blog_provider.dart)، [lib/data_model/blog_mode.dart](lib/data_model/blog_mode.dart).
5. **المكونات والـWidgets:** `MasonryGridView.count`, `AnimatedCrossFade`, `Html` (`flutter_html`), `ShimmerHelper`.
6. **إدارة الحالة:** `BlogProvider` (`ChangeNotifierProvider` في `MultiProvider`) + حالة محلية لشريط البحث.
7. **مصدر البيانات:** **API** (`GET /blog-list` عبر `http.get` مباشرة متجاوزًا `ApiRequest` وبدون `App-Language` أو `BannedUser`).
8. **نقطة الوصول:** من قائمة `Profile` السفلية (ظاهرة دائمًا). لا يوجد مسار GoRouter.
9. **الحالة الحالية:** **جزئية** — شريط البحث غير مفعّل (جميع الـcallbacks فارغة)، واستدعاء `fetchBlogs()` يحدث داخل `build()` مع كل إعادة بناء، وعنوان المقال يتكرر مرتين في البطاقة بدل عرض التصنيف، مع غياب التحديث والـPagination وحالتي الفراغ والخطأ.

---

#### ملفات وشاشات غير مربوطة بالتطبيق (Dead / Orphaned Code — لم تُحتسب كـFeatures)
تطبيقًا لقاعدة عدم افتراض Feature من اسم الملف، تم التحقق من أن الملفات التالية **غير مستوردة أو غير قابلة للوصول** في الكود الفاعل:
- **شاشات غير مستخدمة (13 ملفًا):** [lib/screens/splash.dart](lib/screens/splash.dart)، [lib/screens/inhouse_products.dart](lib/screens/inhouse_products.dart)، [lib/screens/top_sellers.dart](lib/screens/top_sellers.dart)، [lib/screens/guest_checkout_pages/old_guest.dart](lib/screens/guest_checkout_pages/old_guest.dart)، [lib/screens/guest_checkout_pages/complet_guest.dart](lib/screens/guest_checkout_pages/complet_guest.dart)، [lib/screens/payment_method_screen/bkash_screen_copy.dart](lib/screens/payment_method_screen/bkash_screen_copy.dart)، [lib/screens/payment_method_screen/gpo_screen.dart](lib/screens/payment_method_screen/gpo_screen.dart)، [lib/screens/payment_method_screen/proxypay_screen.dart](lib/screens/payment_method_screen/proxypay_screen.dart)، [lib/screens/payment_method_screen/phonepay_screen.dart](lib/screens/payment_method_screen/phonepay_screen.dart)، [lib/screens/payment_method_screen/phonePe/phonePe_provider.dart](lib/screens/payment_method_screen/phonePe/phonePe_provider.dart)، [lib/screens/payment_method_screen/cybersource/cybersource_with_card.dart](lib/screens/payment_method_screen/cybersource/cybersource_with_card.dart)، [lib/screens/payment_method_screen/cybersource/daraz_webview.dart](lib/screens/payment_method_screen/cybersource/daraz_webview.dart)، بالإضافة إلى [lib/screens/payment_method_screen/phonePe/phonePe_screen.dart](lib/screens/payment_method_screen/phonePe/phonePe_screen.dart) (مستورد ومعلق في `checkout.dart`).
- **بيانات وأصول تجريبية غير مستخدمة:** جميع ملفات `lib/dummy_data/*` (17 ملفًا)، ومجلد `dummy_assets/` بالكامل (77 ملفًا، ~7.3 MB مضمّنة في الحزمة عبر `pubspec.yaml` دون استخدام)، وملفا `assets/htmls/`، و21 صورة غير مرجّعة في `assets/`.
- **مكونات ومستودعات وخدمات غير مستخدمة:** [lib/custom/home_all_products.dart](lib/custom/home_all_products.dart)، [lib/custom/home_banner_two.dart](lib/custom/home_banner_two.dart)، [lib/custom/scroll_to_hide_widget.dart](lib/custom/scroll_to_hide_widget.dart)، [lib/ui_elements/list_product_card.dart](lib/ui_elements/list_product_card.dart)، `lib/screens/wishlist/widgets/{home_banner_three,home_banner_four,search_widget}.dart`، [lib/screens/classified_ads/classified_provider.dart](lib/screens/classified_ads/classified_provider.dart)، [lib/screens/classified_ads/claasified_update_model.dart](lib/screens/classified_ads/claasified_update_model.dart)، [lib/repositories/language_repository.dart](lib/repositories/language_repository.dart)، [lib/repositories/pickup_point_repository.dart](lib/repositories/pickup_point_repository.dart)، [lib/repositories/pickup_points_repository.dart](lib/repositories/pickup_points_repository.dart)، [lib/services/navigation_service.dart](lib/services/navigation_service.dart)، [lib/helpers/others_helper.dart](lib/helpers/others_helper.dart)، و[lib/middlewares/unverified_mail.dart](lib/middlewares/unverified_mail.dart) (ملف فارغ).

---

### 4. المكونات المشتركة

فيما يلي تصنيف المكونات والخدمات التي تخدم أكثر من Feature، مع توضيح **نطاق التأثير (Blast Radius)** والملفات التي تتطلب أقصى حذر عند تعديلها مستقبلًا:

#### 1. الهوية البصرية والـTheme
- **[lib/my_theme.dart](lib/my_theme.dart)** — **(خطورة حرجة — مستخدم في 124 ملفًا)**: الألوان الأساسية (`accent_color: #0b79bf`, `mainColor: #F2F1F6`، الرماديات، تدرجات الكوبونات، الظلال، `textTheme1`). أي تعديل هنا يغيّر مظهر التطبيق بالكامل.
- **[lib/main.dart](lib/main.dart#L335-L345)**: `ThemeData` العام (`fontFamily: "PublicSansSerif"`, `fontFamilyFallback: ['NotoSans']`).
- **[lib/custom/box_decorations.dart](lib/custom/box_decorations.dart)** (28 ملفًا)، **[lib/custom/input_decorations.dart](lib/custom/input_decorations.dart)** (7 ملفات)، **[lib/custom/text_styles.dart](lib/custom/text_styles.dart)** (3 ملفات)، **[lib/custom/style.dart](lib/custom/style.dart)** (ملفان).

#### 2. الـWidgets والمكونات المشتركة (Shared Widgets & Common Components)
- **[lib/custom/toast_component.dart](lib/custom/toast_component.dart)** — **(خطورة حرجة — 62 ملفًا / 57 شاشة)**: تنبيهات SnackBar العالمية عبر `OneContext`.
- **[lib/helpers/shimmer_helper.dart](lib/helpers/shimmer_helper.dart)** — **(خطورة حرجة — 59 ملفًا / 49 شاشة)**: جميع هياكل التحميل (Shimmers) في التطبيق.
- **[lib/custom/useful_elements.dart](lib/custom/useful_elements.dart)** — **(خطورة عالية — 33 شاشة)**: أزرار الرجوع الداعمة لـRTL، `backToMain`، الصور الدائرية.
- **[lib/custom/btn.dart](lib/custom/btn.dart)** — **(خطورة عالية — 32 ملفًا / 28 شاشة)**: أزرار `Btn.basic` / `minWidthFixHeight` / `maxWidthFixHeight`.
- **[lib/custom/loading.dart](lib/custom/loading.dart)** — **(خطورة متوسطة — 13 شاشة)**: نافذة التحميل المنبثقة `Loading.show/close`.
- **[lib/ui_elements/product_card.dart](lib/ui_elements/product_card.dart)** — **(خطورة متوسطة — 12 ملفًا / 11 شاشة)**: بطاقة المنتج الأساسية في الأقسام والماركات والبحث والمفضلة والمزادات وعروض اليوم والأكثر مبيعًا.
- **بطاقات ومكونات مشتركة أخرى:** [lib/ui_elements/mini_product_card.dart](lib/ui_elements/mini_product_card.dart) (الرئيسية وتفاصيل المنتج)، [lib/ui_elements/product_card_black.dart](lib/ui_elements/product_card_black.dart) (كل المنتجات وعروض الفلاش)، [lib/ui_elements/auth_ui.dart](lib/ui_elements/auth_ui.dart) (غلاف 4 شاشات مصادقة)، [lib/ui_elements/shop_square_card.dart](lib/ui_elements/shop_square_card.dart)، [lib/ui_elements/brand_square_card.dart](lib/ui_elements/brand_square_card.dart)، [lib/custom/my_widget.dart](lib/custom/my_widget.dart)، [lib/custom/intl_phone_input.dart](lib/custom/intl_phone_input.dart)، [lib/custom/aiz_image.dart](lib/custom/aiz_image.dart)، [lib/screens/common_webview_screen.dart](lib/screens/common_webview_screen.dart) (يُستخدم في الشورتس والسياسات والشروط)، و[lib/screens/wishlist/widgets/page_animation.dart](lib/screens/wishlist/widgets/page_animation.dart) (حركة `fadeRoute` المستخدمة من `Profile` رغم وجوده داخل مجلد `wishlist`).

#### 3. التنقل والحراسة (Navigation & Middlewares)
- **[lib/main.dart](lib/main.dart#L97-L259)**: جدول `GoRouter` ومفتاح `OneContext().key` وغلاف `Directionality` + `WhatsAppFloatingButton`.
- **[lib/custom/aiz_route.dart](lib/custom/aiz_route.dart)** (7 ملفات): انتقالات مخصصة مع تحويل تلقائي إلى `Otp` إذا لم يكن بريد المستخدم مفعّلًا على شاشات `SelectAddress`, `Address`, `Profile`.
- **[lib/middlewares/auth_middleware.dart](lib/middlewares/auth_middleware.dart)**: حراسة مسارات GoRouter المحمية (`/cart`, `/auction_product_bids`, `/auction/purchase_history`).

#### 4. طبقة الشبكة (Network Layer & API Middlewares)
- **[lib/repositories/api-request.dart](lib/repositories/api-request.dart)** — **(خطورة عالية — 37 ملفًا / أغلب الـRepositories)**: نقطة إرسال `GET`/`POST`/`DELETE` وتحقين `commonHeader` و`currencyHeader` وتمرير الاستجابة لـ`AIZApiResponse`.
- **[lib/repositories/aiz_api_response.dart](lib/repositories/aiz_api_response.dart)**، **[lib/middlewares/maintenance.dart](lib/middlewares/maintenance.dart)** (يعرض شاشة صيانة عبر `OneContext` عند `status == "maintenance"`)، **[lib/middlewares/banned_user.dart](lib/middlewares/banned_user.dart)** (يمسح الجلسة ويعيد لـ`/` عند `status == "banned"`)، **[lib/middlewares/group_middleware.dart](lib/middlewares/group_middleware.dart)**.
- **[lib/app_config.dart](lib/app_config.dart)** — **(خطورة حرجة — 80 ملفًا)**: الدومين، `BASE_URL`, `system_key`, `purchase_code`, `WHATSAPP_NUMBER`, اللغة الافتراضية.

#### 5. التخزين المحلي والحالة العالمية (Local Storage & Global State)
- **[lib/helpers/shared_value_helper.dart](lib/helpers/shared_value_helper.dart)** — **(أعلى ملف خطورة في المشروع — 126 ملفًا / 77 شاشة / 795 مرجعًا)**: جميع متغيرات الجلسة والمستخدم واللغة والعملة وflags الـAddons وBusiness Settings.
- **[lib/helpers/system_config.dart](lib/helpers/system_config.dart)** — **(خطورة عالية — 30 ملفًا)**: `systemCurrency`, `defaultCurrency`, `systemUser`, `context`, `isShownSplashScreed`.
- **[lib/helpers/auth_helper.dart](lib/helpers/auth_helper.dart)** (8 ملفات)، **[lib/helpers/addons_helper.dart](lib/helpers/addons_helper.dart)**، **[lib/helpers/business_setting_helper.dart](lib/helpers/business_setting_helper.dart)**.

#### 6. التعريب والأصول (Localization & Assets)
- **[lib/l10n/l10n.dart](lib/l10n/l10n.dart)** — **(خطورة حرجة — 90 ملفًا)** مع [lib/l10n/intl_ar.arb](lib/l10n/intl_ar.arb) و[lib/l10n/intl_en.arb](lib/l10n/intl_en.arb) (764 مفتاحًا؛ يوجد 5 مفاتيح مكررة في `intl_en.arb`)، وغلاف **[lib/custom/lang_text.dart](lib/custom/lang_text.dart)** (47 ملفًا)، و**[lib/lang_config.dart](lib/lang_config.dart)** (184 رمز لغة مقابل لغتين فعليتين فقط في `AppLocalizations`).
- الخطوط في `assets/fonts/` (`PublicSansSerif`, `NotoSans`) والصور النشطة في `assets/` (61 أصلًا مستخدمًا).

#### 7. الأدوات والخدمات التقنية المشتركة (Shared Utilities & Services)
- **[lib/custom/device_info.dart](lib/custom/device_info.dart)** (37 ملفًا)، **[lib/helpers/main_helpers.dart](lib/helpers/main_helpers.dart)** (36 ملفًا: Headers، `convertPrice`, `getParameter`, `userIsLogedIn`)، **[lib/custom/enum_classes.dart](lib/custom/enum_classes.dart)** (`PaymentFor`، 6 ملفات)، **[lib/helpers/string_helper.dart](lib/helpers/string_helper.dart)**، **[lib/helpers/reg_ex_inpur_formatter.dart](lib/helpers/reg_ex_inpur_formatter.dart)**، **[lib/helpers/file_helper.dart](lib/helpers/file_helper.dart)**.
- **[lib/services/analytics_tracker_service.dart](lib/services/analytics_tracker_service.dart)** (8 ملفات: Meta App Events + TikTok MethodChannel + iOS ATT)، **[lib/services/push_notification_service.dart](lib/services/push_notification_service.dart)** (FCM + Local Notifications + التوجيه إلى `OrderDetails` عند إشعار الطلبات).

> **ملخص الملفات الأكثر حساسية قبل أي تعديل مستقبلي:** `shared_value_helper.dart`، `my_theme.dart`، `l10n.dart`، `app_config.dart`، `toast_component.dart`، `shimmer_helper.dart`، `lang_text.dart`، `api-request.dart`، `device_info.dart`، `main_helpers.dart`، `useful_elements.dart`، `btn.dart`، `system_config.dart`، `box_decorations.dart`، `product_card.dart`.

---

### 5. خريطة التنقل

يعتمد التطبيق على **نقطة دخول واحدة** هي `/` ← `Index` ← (`SplashScreen` لمدة ثانيتين ثم `Main`)، ويستخدم تنقلًا هجينًا (`GoRouter` للروابط العميقة وبعض المسارات + `Navigator.push` / `AIZRoute` / `OneContext` لمعظم التنقلات الداخلية):

```text
/ (Index)
 ├── SplashScreen (أول ثانيتين أثناء تحميل الإعدادات)
 └── Main (BottomNavigationBar - 4 تبويبات)
      │
      ├── [Tab 0] Home
      │    ├── Search Bar ──────────────────► Filter (Products / Brands / Sellers)
      │    │                                   ├── BrandSquareCard ──► BrandProducts ──► ProductDetails
      │    │                                   ├── ShopSquareCard  ──► SellerDetails ──► ProductDetails
      │    │                                   └── ProductCard     ──► ProductDetails / AuctionProductsDetails
      │    ├── Carousel / BannerOne / PhotoWidget ──► GoRouter (/product/:slug, /category/:slug, /brand/:slug, ...)
      │    ├── Quick Menu:
      │    │    ├── Today's Deal ───────────► TodaysDealProducts ──► ProductDetails
      │    │    ├── Flash Deal ─────────────► FlashDealList ──► FlashDealProducts ──► ProductDetails
      │    │    ├── Brands ─────────────────► Filter(selected_filter: "brands")
      │    │    └── Top Sellers (vendor) ───► TopSellingProducts ──► ProductDetails
      │    ├── ShgardeShortsSection ────────► /shorts (ShortsScreen / CommonWebviewScreen)
      │    ├── FeaturedCategoriesWidget ────► CategoryProducts ──► CategoryProducts (فرعي) / ProductDetails
      │    ├── FlashDealBanner ─────────────► /flash-deal/:slug (FlashDealProducts)
      │    └── Featured / All Products ─────► ProductDetails
      │                                        ├── ProductReviews
      │                                        ├── VideoDescriptionScreen
      │                                        ├── BrandProducts / SellerDetails
      │                                        ├── Chat (مراسلة البائع)
      │                                        └── Cart
      │
      ├── [Tab 1] CategoryList (Base) ──────► CategoryProducts ──► ProductDetails
      │
      ├── [Tab 2] Cart *(يحوّل إلى Login إذا لم يكن مسجّلًا والضيف معطّل)*
      │    ├── (مسجّل) AIZRoute.push ───────► [OTP إذا البريد غير مفعّل] أو SelectAddress
      │    │                                   ├── Address ──► MapLocation
      │    │                                   └── ShippingInfo
      │    └── (ضيف مفعّل) ─────────────────► GuestCheckoutAddress ──► ShippingInfo
      │                                                                  └── Checkout
      │                                                                       ├── COD / Wallet / Manual ──► OrderList
      │                                                                       ├── 16 بوابة WebView (مثل MyFatoora) ──► OrderList / Wallet / Profile
      │                                                                       └── OfflineScreen ──► OrderDetails / Wallet / UpdatePackage
      │
      └── [Tab 3] Profile (يُدفع عبر routes.push("/dashboard") وليس داخل جسم Main!)
           ├── Header (ضيف) ────────────────► /users/login (Login)
           │                                   ├── Registration ──► Otp / Terms & Privacy WebView
           │                                   └── PasswordForget ──► PasswordOtp ──► Login
           ├── Header Settings Icon (مسجّل فقط) ► Settings
           │                                   ├── ChangeLanguage (يعيد التوجيه إلى "/")
           │                                   ├── CurrencyChange (يعيد التوجيه إلى "/")
           │                                   ├── ProfileEdit
           │                                   ├── Address ──► MapLocation
           │                                   └── Delete Account ──► Home
           ├── Grid Menu (للمسجلين فقط):
           │    ├── Wallet (wallet_system) ─────────► Checkout (WalletRecharge)
           │    ├── OrderList ──────────────────────► OrderDetails ──► RefundRequest / Checkout (Re-pay)
           │    ├── Wishlist ───────────────────────► ProductDetails
           │    ├── Clubpoint (club_point addon) ───► Wallet
           │    ├── NotificationList ───────────────► OrderDetails / GoRouter link
           │    ├── RefundRequest (refund addon)
           │    ├── MessengerList (conversation) ───► Chat
           │    ├── PurchasedDigitalProducts
           │    └── UploadFile (بعد نافذة إذن)
           └── Vertical Card Menu:
                ├── TopSellingProducts
                ├── WholesalesScreen (wholesale addon)
                ├── BlogListScreen ─────────────────► BlogDetailsScreen
                ├── DigitalProducts ────────────────► DigitalProductDetails
                ├── Coupons ────────────────────────► CouponProducts
                ├── MyClassifiedAds (classified) ───► ClassifiedProductAdd / Edit (──► UploadFile) / UpdatePackage (──► Checkout)
                ├── ClassifiedAds (classified) ─────► ClassifiedAdsDetails
                ├── LastViewProduct (last_viewed + مسجّل)
                ├── Auction Menu (auction addon) ───► AuctionProducts / AuctionBiddedProducts / AuctionPurchaseHistory
                └── FollowedSellers (vendor + مسجّل) ► SellerDetails

[Global Overlays خارج شجرة الشاشات]
 • WhatsAppFloatingButton: ظاهر في كل المسارات عدا (/users/login, /users/registration, /shorts, /offers)
 • MaintenanceMiddleware Overlay: يغطي التطبيق عبر OneContext عند استجابة maintenance
 • PushNotificationService: يفتح OrderDetails عند الضغط على إشعار طلب
```

---

### 6. ترتيب مقترح للعمل مستقبلًا (لتحسين UI/UX كل Feature على حدة)

ترتيب منطقي متدرّج يبدأ بالتجربة الأكثر استخدامًا وتأثيرًا على التحويل (Conversion) والأساس البصري المشترك، ثم يتدرج نحو الميزات المساندة والإضافات الثانوية:

1. **الأساس التمهيدي: مراجعة المكونات المشتركة عالية التأثير (بحذر)** — مثل بطاقات المنتجات (`ProductCard`, `ProductCardBlack`, `MiniProductCard`)، الأزرار والحقول، والـAppBars؛ لأن توحيدها يرفع جودة عشرات الشاشات دفعة واحدة.
2. **المسار التجاري الحرج (Core Purchase Funnel — أعلى أولوية):**
   - **الشاشة الرئيسية والاكتشاف (`Home` + `Main`)** وشاشة **البداية (`SplashScreen`)** — *(ملاحظة: توجد تعديلات حالية قيد العمل على `Home` و`Main` في بيئة المشروع)*.
   - **شورتس وعروض الفيديو (`ShgardeShortsSection` + `ShortsScreen`)** — ميزة مميزة لهوية Shgarde وتظهر مباشرة في الرئيسية.
   - **تفاصيل المنتج والتقييمات (`ProductDetails` + `ProductReviews`)** — أهم شاشة لقرار الشراء.
   - **السلة (`Cart`)** ثم **إتمام الطلب والشحن والدفع (`SelectAddress`, `GuestCheckoutAddress`, `ShippingInfo`, `Checkout`, `MyFatooraScreen`/`OfflineScreen`)** — لأن أي تعثر هنا يوقف المبيعات مباشرة.
3. **مسار الاكتشاف والبحث (Discovery & Navigation):**
   - **البحث والفلترة (`Filter`)** — أولوية عالية لوجود قصور وظيفي في البحث النصي الحر والفلترة.
   - **الأقسام والماركات (`CategoryList`, `CategoryProducts`, `BrandProducts`)**.
   - **العروض والمجموعات (`FlashDealList`, `FlashDealProducts`, `TodaysDealProducts`, `TopSellingProducts`, `LastViewProduct`)**.
4. **مسار الحساب وما بعد الشراء (Account & Retention):**
   - **المصادقة واستعادة الحساب (`Login`, `Registration`, `Otp`, `PasswordForget`, `PasswordOtp`)**.
   - **الملف الشخصي والإعدادات (`Profile`, `Settings`, `ProfileEdit`, `ChangeLanguage`, `CurrencyChange`)** — خاصة إتاحة اللغة والعملة للزوار وحل تثبيت العملة.
   - **إدارة الطلبات والاسترجاع (`OrderList`, `OrderDetails`, `RefundRequest`)** و**العناوين والخريطة (`Address`, `MapLocation`)**.
   - **قائمة المفضلة (`Wishlist`)** و**الإشعارات (`NotificationList`)** و**المحادثات وواتساب (`MessengerList`, `Chat`, `WhatsAppFloatingButton`)**.
5. **الميزات الترويجية والمالية المساندة (Loyalty & Marketplace):**
   - **المحفظة ونقاط الولاء (`Wallet`, `Clubpoint`)** و**الكوبونات (`Coupons`, `CouponProducts`)**.
   - **المتاجر والمتاجر المتابَعة (`SellerDetails`, `FollowedSellers`)**.
6. **الإضافات والوحدات الاختيارية (حسب تفعيلها الفعلي على سيرفر Shgarde):**
   - **المنتجات الرقمية (`DigitalProducts`, `PurchasedDigitalProducts`)**، **البيع بالجملة (`WholesalesScreen`)**، **المدونة (`Blog`)**، **المزادات (`Auctions`)**، **الإعلانات المبوبة والباقات ورفع الملفات (`Classifieds`, `Packages`, `UploadFile`)**.
   - *(ملاحظة تنظيمية: قبل تحسين هذه الوحدات، يُنصح بالتأكد من أي Addons مفعّلة فعليًا على `shgarde.com` لتفادي استثمار وقت في وحدات معطّلة من السيرفر، وتنظيف الملفات والأصول الميتة لاحقًا).*

---

### 7. تأكيد سلامة المشروع وحدود الفحص

- **تأكيد عدم تعديل ملفات التطبيق:** لم يتم تعديل أو حذف أو إعادة تسمية أي ملف من ملفات الكود أو الإعدادات أو الأصول في المشروع، ولم تُثبّت أي حزم؛ التغيير الوحيد الذي تم بناءً على طلب المستخدم اللاحق هو إنشاء ملف التقرير هذا (`PROJECT_AUDIT_REPORT.md`) في جذر المشروع. (التعديلات الـ15 غير المرحّلة ومجلد `صور التعديلات/` كانت موجودة مسبقًا قبل بدء جلسة الفحص وبقيت دون أي تغيير).
- **أجزاء لم تُفحص بالتفصيل الكامل وسبب ذلك:**
  1. **الشاشات الـ15 المتبقية لبوابات الدفع في `lib/screens/payment_method_screen/`** (بخلاف `MyFatooraScreen` و`OfflineScreen` وربط الجميع داخل `checkout.dart`): تم التحقق من استيرادها وربطها بالـ`Checkout` وبالمستودعات ومصادرها، ولم تُقرأ سطرًا بسطر لتشابه نمطها كشاشات WebView قياسية من القالب.
  2. **نماذج البيانات الفردية الـ103 في `lib/data_model/`**: تم التحقق من وجودها وربطها بالمستودعات وقراءة النماذج ذات الصلة بالملاحظات الفعلية فقط دون مراجعة جميع ملفات الـJSON parsing سطرًا بسطر.
  3. **الحالة الحية لـFlags السيرفر (`/addons` و`/business-settings`):** نظرًا لأن الفحص Read-only دون تشغيل التطبيق أو استدعاء APIs الحية، فإن تفعيل أو تعطيل الوحدات الشرطية (المزادات، الإعلانات المبوبة، الجملة، المحفظة، نقاط الولاء، الدردشة، الاسترجاع، الشراء كضيف، تعدد البائعين) على سيرفر الإنتاج `shgarde.com` يعتمد على استجابة السيرفر وقت التشغيل ولا يمكن الجزم بحالته التشغيلية الحية من الكود الثابت وحده.
  4. **الملفات الثنائية (الصور، الخطوط، وملفات `.jks`):** تم حصرها والتحقق من مراجعها وأحجامها على القرص دون فحص محتواها البصري (بما في ذلك لقطات الشاشة داخل `صور التعديلات/`).
