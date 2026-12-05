import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';

import 'backend/toktok_backend.dart';
import 'backend/ride_repository.dart';
import 'backend/location_service.dart';
import 'backend/map_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ToktokBackend.initialize();
  runApp(const ToktokApp());
}

const ink = Color(0xFF202124);
const yellow = Color(0xFFFFC928);
const paper = Color(0xFFF7F7F5);
const muted = Color(0xFF73777D);
const green = Color(0xFF18865A);

class ToktokApp extends StatelessWidget {
  const ToktokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'توكتوك',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: yellow),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    color: yellow,
                    borderRadius: BorderRadius.circular(34),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 22,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.electric_rickshaw,
                    size: 72,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'توكتوك',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'مشوارك أسهل وأسرع',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: muted),
              ),
              const Spacer(),
              const Text(
                'تسجيل الدخول',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                text: 'أنا عميل',
                icon: Icons.person_pin_circle_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegistrationScreen(role: 'customer')),
                ),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                text: 'أنا سائق',
                icon: Icons.electric_rickshaw_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegistrationScreen(role: 'driver')),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'تلا والقرى المجاورة',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}


class RegistrationScreen extends StatefulWidget {
  final String role;
  const RegistrationScreen({super.key, required this.role});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final otpController = TextEditingController();
  final repository = RideRepository();
  final emailController = TextEditingController();
  final Map<String, PlatformFile?> driverDocuments = {
    'national_id_front': null,
    'national_id_back': null,
    'criminal_record': null,
    'phone_ownership': null,
  };

  bool otpSent = false;
  bool isLoading = false;

  bool get isDriver => widget.role == 'driver';

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    otpController.dispose();
    emailController.dispose();
    super.dispose();
  }

  String get phoneE164 {
    final digits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('01') && digits.length == 11) {
      return '+20${digits.substring(1)}';
    }
    if (digits.startsWith('20') && digits.length == 12) {
      return '+$digits';
    }
    return '';
  }

  bool get phoneLooksValid => phoneE164.isNotEmpty;

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> submitRegistration() async {
    if (nameController.text.trim().isEmpty || !phoneLooksValid) {
      showMessage('الاسم ورقم الموبايل المصري مطلوبان');
      return;
    }

    if (isDriver && driverDocuments.values.any((file) => file == null)) {
      showMessage('ارفع بطاقة الرقم القومي من الوجهين والفيش والتشبيه وإثبات ملكية الخط');
      return;
    }

    if (!ToktokBackend.isConfigured) {
      showMessage('التسجيل الفعلي يحتاج ربط خادم توكتوك أولًا. يمكنك استعراض الواجهة التجريبية.');
      return;
    }

    setState(() => isLoading = true);
    try {
      if (!otpSent) {
        await repository.sendPhoneOtp(phoneE164);
        if (!mounted) return;
        setState(() => otpSent = true);
        showMessage('تم إرسال رمز التحقق إلى رقمك');
        return;
      }

      final token = otpController.text.trim();
      if (token.length < 4) {
        showMessage('أدخل رمز التحقق الذي وصلك');
        return;
      }

      await repository.verifyPhoneOtp(
        phoneE164: phoneE164,
        token: token,
      );
      await repository.completeProfile(
        nameController.text.trim(),
        email: isDriver ? null : (emailController.text.trim().isEmpty ? null : emailController.text.trim()),
      );

      var profile = await repository.currentProfile();
      if (isDriver) {
        if (profile['role'] != 'driver') await repository.applyAsDriver();
        final uploads = <String, ({String fileName, Uint8List bytes})>{};
        for (final entry in driverDocuments.entries) {
          final file = entry.value!;
          if (file.bytes == null) throw StateError('تعذر قراءة الملف ${entry.key}');
          uploads[entry.key] = (fileName: file.name, bytes: file.bytes!);
        }
        await repository.uploadDriverDocuments(uploads);
        profile = await repository.currentProfile();
      }

      if (!mounted) return;
      final isRegisteredDriver = profile['role'] == 'driver';
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => isRegisteredDriver
              ? const DriverHome()
              : const CustomerHome(),
        ),
        (_) => false,
      );
    } catch (error) {
      showMessage('تعذر إكمال التسجيل: $error');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isDriver ? 'تسجيل السائق' : 'تسجيل العميل')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 18),
          Icon(isDriver ? Icons.electric_rickshaw : Icons.person_pin_circle_outlined,
              size: 58, color: ink),
          const SizedBox(height: 16),
          Text(
            isDriver ? 'انضم إلى توكتوك كسائق' : 'أهلاً بيك في توكتوك',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: ink),
          ),
          const SizedBox(height: 8),
          Text(
            isDriver
                ? 'سجّل بياناتك، وسيتم مراجعة طلبك قبل تفعيل استقبال الرحلات.'
                : 'أدخل بياناتك للبدء في طلب مشاويرك داخل تلا والقرى المجاورة.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: nameController,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              labelText: 'الاسم بالكامل',
              prefixIcon: const Icon(Icons.person_outline),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
          if (!isDriver) ...[
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                labelText: 'البريد الإلكتروني (اختياري)',
                prefixIcon: const Icon(Icons.email_outlined),
                filled: true, fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            textAlign: TextAlign.right,
            enabled: !otpSent,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'رقم الموبايل المصري',
              hintText: '01xxxxxxxxx',
              prefixIcon: const Icon(Icons.phone_android),
              suffixText: '+20',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              helperText: 'يمكن إدخال الرقم بصيغة 01 أو 20',
            ),
          ),
          if (isDriver) ...[
            const SizedBox(height: 22),
            const Text('مستندات السائق (كلها إلزامية)', textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: ink)),
            const SizedBox(height: 8),
            const Text('ارفع صورًا واضحة أو ملفات PDF. لن يتم تفعيل حسابك قبل مراجعة الإدارة.',
              textAlign: TextAlign.right, style: TextStyle(color: muted, height: 1.5)),
            const SizedBox(height: 10),
            ...[
              ('national_id_front', 'بطاقة الرقم القومي — الوجه الأمامي'),
              ('national_id_back', 'بطاقة الرقم القومي — الوجه الخلفي'),
              ('criminal_record', 'فيش وتشبيه جنائي'),
              ('phone_ownership', 'إثبات رسمي أن خط الموبايل مسجل باسمك'),
            ].map((item) => _DriverDocumentPicker(
              title: item.$2,
              file: driverDocuments[item.$1],
              onPicked: (file) => setState(() => driverDocuments[item.$1] = file),
            )),
          ],
          if (otpSent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'رمز التحقق SMS',
                prefixIcon: const Icon(Icons.lock_outline),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 22),
          PrimaryButton(
            text: isLoading
                ? 'جارٍ التنفيذ...'
                : otpSent
                    ? 'تأكيد الرمز والدخول'
                    : 'إرسال رمز التحقق',
            icon: otpSent ? Icons.verified_user_outlined : Icons.sms_outlined,
            onPressed: isLoading ? null : submitRegistration,
          ),
          if (otpSent)
            TextButton(
              onPressed: isLoading
                  ? null
                  : () => setState(() {
                        otpSent = false;
                        otpController.clear();
                      }),
              child: const Text('تغيير رقم الموبايل'),
            ),
          const SizedBox(height: 12),
          SecondaryButton(
            text: 'استعراض الواجهة (تجريبي)',
            icon: Icons.visibility_outlined,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => isDriver ? const DriverHome() : const CustomerHome(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isDriver)
            const Text(
              'ملاحظة: تفعيل حساب السائق يتطلب مراجعة البيانات والمستندات واعتماد الإدارة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12, height: 1.5),
            ),
        ],
      ),
    );
  }
}

class _DriverDocumentPicker extends StatelessWidget {
  final String title;
  final PlatformFile? file;
  final ValueChanged<PlatformFile> onPicked;
  const _DriverDocumentPicker({required this.title, required this.file, required this.onPicked});

  Future<void> _pick(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final selected = result.files.single;
    if (selected.size > 10 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حجم الملف يجب ألا يتجاوز 10 ميجابايت')),
      );
      return;
    }
    onPicked(selected);
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(file == null ? Icons.upload_file_outlined : Icons.check_circle, color: file == null ? muted : green),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(title, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(file?.name ?? 'لم يتم اختيار ملف', textAlign: TextAlign.right,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 11)),
      ])),
      TextButton(onPressed: () => _pick(context), child: Text(file == null ? 'اختيار' : 'تغيير')),
    ]),
  );
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  final repository = RideRepository();
  final locationService = LocationService();
  GoogleMapController? mapController;
  LatLng? pickupPoint;
  LatLng? destinationPoint;
  bool locating = false;
  List<Map<String, dynamic>> areas = const [];
  String? pickupAreaId;
  String? destinationAreaId;
  double? quotedFare;
  bool loading = false;
  String? errorMessage;
  String? createdRideId;

  @override
  void initState() {
    super.initState();
    if (ToktokBackend.isConfigured) _loadAreas();
  }

  Future<void> _loadAreas() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final result = await repository.serviceAreas();
      if (!mounted) return;
      setState(() {
        areas = result;
        pickupAreaId ??= result.isNotEmpty ? result.first['id'] as String : null;
        destinationAreaId ??= result.length > 1 ? result[1]['id'] as String : null;
      });
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String areaLabel(String? id) {
    final matches = areas.where((item) => item['id'] == id);
    if (matches.isEmpty) return '';
    final area = matches.first;
    return '${area['name']} - ${area['city']}';
  }

  Future<void> _locatePickup() async {
    if (!MapConfig.isConfigured) {
      setState(() => errorMessage = 'مفتاح الخرائط غير مضاف إلى نسخة التطبيق.');
      return;
    }
    setState(() {
      locating = true;
      errorMessage = null;
    });
    try {
      final position = await locationService.currentPosition();
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => pickupPoint = point);
      await mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(point, 16),
      );
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _getFare() async {
    if (!ToktokBackend.isConfigured) {
      setState(() => errorMessage = 'ربط قاعدة البيانات مطلوب لعرض الأجرة المعتمدة.');
      return;
    }
    if (pickupAreaId == null || destinationAreaId == null ||
        pickupAreaId == destinationAreaId) {
      setState(() => errorMessage = 'اختر منطقتي الانطلاق والوصول بشكل صحيح.');
      return;
    }
    setState(() {
      loading = true;
      errorMessage = null;
      quotedFare = null;
      createdRideId = null;
    });
    try {
      final quote = await repository.quoteRide(
        pickupAreaId: pickupAreaId!,
        destinationAreaId: destinationAreaId!,
      );
      if (!mounted) return;
      setState(() => quotedFare = (quote['fare_egp'] as num).toDouble());
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _requestRide() async {
    if (quotedFare == null || pickupAreaId == null || destinationAreaId == null) return;
    if (pickupPoint == null || destinationPoint == null) {
      setState(() => errorMessage = 'حدد موقع الانطلاق والوجهة على الخريطة أولًا.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد طلب الرحلة'),
        content: Text(
          'من: ${areaLabel(pickupAreaId)}\nإلى: ${areaLabel(destinationAreaId)}\nالأجرة المعتمدة: ${quotedFare!.toStringAsFixed(2)} جنيه',
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأكيد الطلب'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final rideId = await repository.requestRide(
        pickupAreaId: pickupAreaId!,
        destinationAreaId: destinationAreaId!,
        pickupLabel: areaLabel(pickupAreaId),
        destinationLabel: areaLabel(destinationAreaId),
        pickupLat: pickupPoint!.latitude,
        pickupLng: pickupPoint!.longitude,
        destinationLat: destinationPoint!.latitude,
        destinationLng: destinationPoint!.longitude,
      );
      if (!mounted) return;
      setState(() => createdRideId = rideId);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال طلب الرحلة بنجاح')),
      );
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('توكتوك', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            onPressed: ToktokBackend.isConfigured ? _loadAreas : null,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث المناطق',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          if (MapConfig.isConfigured)
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 225,
                child: GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(30.67980, 30.94364),
                    zoom: 14,
                  ),
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  markers: {
                    if (pickupPoint != null)
                      Marker(
                        markerId: const MarkerId('pickup'),
                        position: pickupPoint!,
                        infoWindow: const InfoWindow(title: 'نقطة الانطلاق'),
                      ),
                    if (destinationPoint != null)
                      Marker(
                        markerId: const MarkerId('destination'),
                        position: destinationPoint!,
                        infoWindow: const InfoWindow(title: 'الوجهة'),
                      ),
                  },
                  onMapCreated: (controller) => mapController = controller,
                  onTap: (point) => setState(() {
                    destinationPoint = point;
                    quotedFare = null;
                  }),
                ),
              ),
            )
          else
            Container(
              height: 225,
              decoration: BoxDecoration(
                color: const Color(0xFFE7E9E6),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.map_outlined, size: 70, color: Color(0xFF9AA09A)),
                    SizedBox(height: 8),
                    Text('الخريطة ستظهر بعد إضافة مفتاح Google Maps',
                        style: TextStyle(fontSize: 12, color: muted)),
                  ],
                ),
              ),
            ),
          if (MapConfig.isConfigured) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: locating ? null : _locatePickup,
                    icon: const Icon(Icons.my_location),
                    label: Text(locating ? 'جارٍ تحديد الموقع...' : 'استخدم موقعي كنقطة انطلاق'),
                  ),
                ),
              ],
            ),
            const Text(
              'اضغط على الخريطة لتحديد الوجهة. علامة الموقع الأخضر للانطلاق والعلامة الأخرى للوجهة.',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ],
          const SizedBox(height: 22),
          const Text(
            'رايح فين؟',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink),
          ),
          const SizedBox(height: 14),
          if (!ToktokBackend.isConfigured)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'اختيار المناطق وعرض الأجرة وطلب الرحلة ستعمل بعد ربط قاعدة بيانات توكتوك وإضافة المناطق والأسعار المعتمدة.',
                textAlign: TextAlign.right,
                style: TextStyle(color: muted, height: 1.5),
              ),
            )
          else ...[
            DropdownButtonFormField<String>(
              value: pickupAreaId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'منطقة الانطلاق',
                prefixIcon: const Icon(Icons.trip_origin, color: green),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              items: areas.map((area) {
                final id = area['id'] as String;
                return DropdownMenuItem(
                  value: id,
                  child: Text('${area['name']} - ${area['city']}'),
                );
              }).toList(),
              onChanged: loading ? null : (value) => setState(() {
                pickupAreaId = value;
                quotedFare = null;
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: destinationAreaId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'الوجهة',
                prefixIcon: const Icon(Icons.location_on_outlined, color: ink),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              items: areas.map((area) {
                final id = area['id'] as String;
                return DropdownMenuItem(
                  value: id,
                  child: Text('${area['name']} - ${area['city']}'),
                );
              }).toList(),
              onChanged: loading ? null : (value) => setState(() {
                destinationAreaId = value;
                quotedFare = null;
              }),
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(errorMessage!, textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.red)),
          ],
          if (quotedFare != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('الأجرة المعتمدة', textAlign: TextAlign.right,
                      style: TextStyle(color: muted)),
                  const SizedBox(height: 6),
                  Text('${quotedFare!.toStringAsFixed(2)} جنيه',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: ink)),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    text: 'تأكيد وطلب توكتوك',
                    icon: Icons.electric_rickshaw,
                    onPressed: loading ? null : _requestRide,
                  ),
                ],
              ),
            ),
          ],
          if (createdRideId != null) ...[
            const SizedBox(height: 10),
            Text('رقم الرحلة: $createdRideId',
                textAlign: TextAlign.center,
                style: const TextStyle(color: green, fontSize: 12)),
          ],
          const SizedBox(height: 14),
          PrimaryButton(
            text: loading ? 'جارٍ التحميل...' : 'اعرض الأجرة',
            icon: Icons.arrow_back_rounded,
            onPressed: loading || areas.isEmpty ? null : _getFare,
          ),
          const SizedBox(height: 10),
          const Text(
            'الدفع نقدًا للسائق عند انتهاء الرحلة',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomBar(),
    );
  }
}

class DriverHome extends StatefulWidget {
  const DriverHome({super.key});

  @override
  State<DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<DriverHome> {
  final repository = RideRepository();
  final locationService = LocationService();
  StreamSubscription? locationSubscription;
  bool online = false;
  bool loading = false;
  bool approved = false;
  bool onTrip = false;
  String? approvalStatus;
  String? errorMessage;
  List<Map<String, dynamic>> requests = const [];

  bool get backendConnected => ToktokBackend.isConfigured;

  @override
  void initState() {
    super.initState();
    if (backendConnected) _refreshDriverData();
  }

  Future<void> _refreshDriverData() async {
    if (!backendConnected) return;
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final driver = await repository.driverDetails();
      final nextApproval = driver['approval_status'] as String?;
      final nextOnline = driver['availability'] == 'online';
      List<Map<String, dynamic>> nextRequests = const [];
      if (nextApproval == 'approved' && nextOnline) {
        nextRequests = await repository.availableRides();
      }
      if (!mounted) return;
      setState(() {
        approvalStatus = nextApproval;
        approved = nextApproval == 'approved';
        online = nextOnline;
        onTrip = driver['availability'] == 'on_trip';
        requests = nextRequests;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggleAvailability() async {
    if (!backendConnected) {
      setState(() => online = !online);
      return;
    }
    if (!approved || loading) return;
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final nextOnline = !online;
      if (nextOnline) {
        final position = await locationService.currentPosition();
        await repository.updateDriverLocation(
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }
      await repository.setDriverAvailability(nextOnline);
      if (nextOnline) {
        await locationSubscription?.cancel();
        locationSubscription = locationService.watchPosition().listen(
          (position) {
            repository.updateDriverLocation(
              latitude: position.latitude,
              longitude: position.longitude,
            ).catchError((Object error) {
              if (mounted) setState(() => errorMessage = error.toString());
            });
          },
          onError: (Object error) {
            if (mounted) setState(() => errorMessage = error.toString());
          },
        );
      } else {
        await locationSubscription?.cancel();
        locationSubscription = null;
      }
      await _refreshDriverData();
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }


  Future<void> _acceptRequest(String rideId) async {
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      await repository.acceptRide(rideId);
      await _refreshDriverData();
    } catch (error) {
      if (mounted) setState(() => errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    locationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waitingForApproval = backendConnected && approvalStatus != 'approved';
    return Scaffold(
      appBar: AppBar(
        title: const Text('حساب السائق', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          if (backendConnected)
            IconButton(
              onPressed: loading ? null : _refreshDriverData,
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث البيانات',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'حالة استقبال الرحلات',
                  textAlign: TextAlign.right,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Text(
                  waitingForApproval
                      ? 'حسابك قيد المراجعة'
                      : onTrip
                          ? 'أنت في رحلة الآن'
                          : online
                          ? backendConnected
                              ? 'أنت متصل الآن'
                              : 'أنت متصل الآن (محليًا)'
                          : 'أنت غير متصل',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (waitingForApproval) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'لن تتمكن من استقبال الرحلات قبل اعتماد بياناتك من الإدارة.',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: Colors.white70, height: 1.5),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: online ? Colors.white : yellow,
                    foregroundColor: ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: loading || waitingForApproval || onTrip ? null : _toggleAvailability,
                  child: Text(
                    loading
                        ? 'جارٍ التحديث...'
                        : online
                            ? 'إيقاف استقبال الطلبات'
                            : 'بدء استقبال الطلبات',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (!backendConnected)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'وضع استعراض تجريبي — الاتصال محلي ولا يستقبل طلبات حقيقية.',
                      textAlign: TextAlign.right,
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(errorMessage!, textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          const Text(
            'ملخص اليوم',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(child: StatCard(title: 'الرحلات', value: '—', icon: Icons.route_outlined)),
              SizedBox(width: 10),
              Expanded(child: StatCard(title: 'الإيراد', value: '— ج.م', icon: Icons.payments_outlined)),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('الطلبات الجديدة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                if (!backendConnected)
                  const Text('طلبات الرحلات الفعلية ستظهر هنا بعد ربط النظام الخلفي.',
                      textAlign: TextAlign.right,
                      style: TextStyle(color: muted, fontSize: 13))
                else if (waitingForApproval)
                  const Text('لا يمكن عرض الطلبات قبل اعتماد حساب السائق.',
                      style: TextStyle(color: muted))
                else if (!online)
                  const Text('فعّل استقبال الرحلات لتظهر الطلبات المتاحة.',
                      style: TextStyle(color: muted))
                else if (requests.isEmpty)
                  const Text('لا توجد طلبات متاحة حاليًا.',
                      style: TextStyle(color: muted))
                else
                  ...requests.map((ride) {
                    final rideId = ride['ride_id'] as String;
                    return Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: paper,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('من: ${ride['pickup_label'] ?? '—'}',
                              textAlign: TextAlign.right),
                          const SizedBox(height: 5),
                          Text('إلى: ${ride['destination_label'] ?? '—'}',
                              textAlign: TextAlign.right),
                          const SizedBox(height: 5),
                          Text('الأجرة: ${ride['fare_egp'] ?? '—'} ج.م',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: loading ? null : () => _acceptRequest(rideId),
                            child: const Text('قبول الرحلة'),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomBar(),
    );
  }
}

class LocationTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;

  const LocationTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.edit_location_alt_outlined, color: muted),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: muted)),
                const SizedBox(height: 3),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: ink)),
              ],
            ),
            const SizedBox(width: 12),
            Icon(icon, color: color, size: 12),
          ],
        ),
      );
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Icon(icon, color: muted),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
            Text(title, style: const TextStyle(color: muted)),
          ],
        ),
      );
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onPressed;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
}

class SecondaryButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onPressed;

  const SecondaryButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: Color(0xFFD8DADD)),
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key});

  @override
  Widget build(BuildContext context) => NavigationBar(
        height: 68,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 0) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SimpleDestinationScreen(
                title: index == 1 ? 'رحلاتي' : 'حسابي',
                icon: index == 1 ? Icons.receipt_long_outlined : Icons.person_outline,
                message: index == 1
                    ? 'سجل الرحلات سيظهر هنا بعد تسجيل الدخول وربط قاعدة البيانات.'
                    : 'بيانات الحساب وإعداداته ستتاح بعد تفعيل التسجيل والتحقق.',
              ),
            ),
          );
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'الرحلات'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      );
}

class SimpleDestinationScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;

  const SimpleDestinationScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 64, color: ink),
                const SizedBox(height: 18),
                Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Text(message, textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.6)),
              ],
            ),
          ),
        ),
      );
}
