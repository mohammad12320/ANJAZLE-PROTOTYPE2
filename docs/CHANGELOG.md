# Changelog

## 2026-12 — Maps + live tracking + UI motion
- Google Maps: location picker, providers map, live provider tracking (see MAPS_SETUP_AR.md).
- New Firestore rules + tests for `requests/{id}/tracking/provider`.
- New UI system: gradients per service, animated floating nav bar, smooth page transitions, skeleton loaders, confetti, haptics.
- Error handling added to accept/decline/cancel/rating/chat actions.



## 2026-12-09 — اكتشاف مقدمي الخدمة القريبين
- طلب إذن الموقع عند أول دخول إلى الصفحة الرئيسية مع إبقاء التطبيق قابلاً للاستخدام عند الرفض.
- عرض أقرب مقدمي الخدمة الموثقين من جميع التصنيفات اعتماداً على GeoHash والمسافة المحسوبة.
- إضافة فتح الاتجاهات إلى Google Maps لكل مقدم خدمة.
- إضافة فهرس Firestore للاستعلام الجغرافي العام.
- إيقاف بناء APK إذا كانت أسرار توقيع الإصدار الدائمة ناقصة أو غير صالحة.
