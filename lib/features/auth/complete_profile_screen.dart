import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils/geohash.dart';
import '../../data/models/service_catalog.dart';
import '../../core/utils/friendly_error.dart';

class CompleteProfileScreen extends StatefulWidget {
  final VoidCallback onCompleted;

  const CompleteProfileScreen({super.key, required this.onCompleted});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();

  bool _isProvider = false;
  String _selectedService = 'plumber';
  double? _lat;
  double? _lon;
  bool _locating = false;
  File? _verificationDoc;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _detectLocation() async {
    setState(() => _locating = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw Exception('يرجى تفعيل صلاحية الموقع من الإعدادات');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lon = pos.longitude;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تحديد الموقع. ${friendlyError(e)}')),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickDocument() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (picked != null) {
      setState(() => _verificationDoc = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    if (_isProvider && (_lat == null || _lon == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد موقع تقديم الخدمة أولاً')),
      );
      return;
    }

    if (AppConfig.storageUploads && _isProvider && _verificationDoc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إرفاق صورة الهوية أو الرخصة للتوثيق')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final db = FirebaseFirestore.instance;

      String? docUrl;
      if (AppConfig.storageUploads && _isProvider && _verificationDoc != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('verification/$uid/id_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await ref.putFile(_verificationDoc!, SettableMetadata(contentType: 'image/jpeg'));
        docUrl = await ref.getDownloadURL();
      }

      final batch = db.batch();
      final userRef = db.collection('users').doc(uid);
      final userData = <String, dynamic>{
        'name': _nameCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'role': _isProvider ? 'provider' : 'client',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      // Location is optional for customers and requested only after an
      // explicit tap. Providers need a service-area location to be listed.
      if (_lat != null && _lon != null) {
        userData['location'] = GeoPoint(_lat!, _lon!);
        userData['geohash'] = GeoHash.encode(_lat!, _lon!, precision: 9);
        userData['locationUpdatedAt'] = FieldValue.serverTimestamp();
      }
      batch.set(userRef, userData, SetOptions(merge: true));

      final privateRef = userRef.collection('private').doc('contact');
      batch.set(privateRef, {
        'phone': _phoneCtrl.text.trim(),
      }, SetOptions(merge: true));

      if (_isProvider) {
        final geohash = GeoHash.encode(_lat!, _lon!, precision: 9);
        final provRef = db.collection('providers').doc(uid);
        final existing = await provRef.get();
        if (existing.exists) {
          // Editing an existing provider: never touch verified / rating /
          // subscription fields (Firestore rules forbid it).
          final update = <String, dynamic>{
            'name': _nameCtrl.text.trim(),
            'service': _selectedService,
            'city': _cityCtrl.text.trim(),
            'bio': _bioCtrl.text.trim(),
            'location': GeoPoint(_lat!, _lon!),
            'geohash': geohash,
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (docUrl != null) update['verificationDocUrl'] = docUrl;
          batch.update(provRef, update);
        } else {
          batch.set(provRef, {
            'name': _nameCtrl.text.trim(),
            'service': _selectedService,
            'city': _cityCtrl.text.trim(),
            'bio': _bioCtrl.text.trim(),
            'available': true,
            'verified': false,
            'verificationDocUrl': docUrl,
            'ratingSum': 0,
            'ratingCount': 0,
            'location': GeoPoint(_lat!, _lon!),
            'geohash': geohash,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      await batch.commit();
      if (!mounted) return;
      widget.onCompleted();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر حفظ البيانات. ${friendlyError(e)}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إكمال الملف الشخصي')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                title: const Text('التسجيل كمزوّد خدمة'),
                subtitle: const Text('فعّل الخيار إذا كنت ترغب باستقبال طلبات العملاء'),
                value: _isProvider,
                onChanged: (v) {
                  setState(() => _isProvider = v);
                  if (v && _lat == null) _detectLocation();
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل الاسم' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                validator: (v) => (v == null || v.trim().length < 8) ? 'أدخل رقم هاتف صحيح' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cityCtrl,
                decoration: const InputDecoration(labelText: 'المدينة'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل المدينة' : null,
              ),
              if (_isProvider) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedService,
                  decoration: const InputDecoration(labelText: 'نوع الخدمة'),
                  items: ServiceCatalog.all
                      .map((s) => DropdownMenuItem(value: s.id, child: Text('${s.emoji} ${s.title}')))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedService = v ?? 'plumber'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'نبذة مختصرة عن خبرتك'),
                  validator: (v) => (_isProvider && (v == null || v.trim().isEmpty))
                      ? 'أدخل نبذة مختصرة'
                      : null,
                ),
                const SizedBox(height: 12),
                if (AppConfig.storageUploads)
                OutlinedButton.icon(
                  onPressed: _pickDocument,
                  icon: const Icon(Icons.badge_outlined),
                  label: Text(
                    _verificationDoc == null
                        ? 'إرفاق صورة الهوية أو الرخصة'
                        : 'تم إرفاق المستند ✓',
                  ),
                )
                else
                  const Text(
                    'سيتواصل معك فريقنا لتوثيق حسابك قبل ظهورك للعملاء.',
                    style: TextStyle(height: 1.5),
                  ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _locating ? null : _detectLocation,
                icon: _locating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
                label: Text(
                  _lat == null
                      ? 'تحديد موقعي الحالي (اختياري للعميل)'
                      : 'تم تحديد الموقع: ${_lat!.toStringAsFixed(4)}, ${_lon!.toStringAsFixed(4)}',
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'لن نطلب تحديث موقعك باستمرار. يمكنك عدم مشاركة موقعك كعميل وتحديده لاحقاً.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('حفظ ومتابعة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
