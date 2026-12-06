import 'package:flutter/material.dart';

void main() => runApp(const ForeraApp());
const orange = Color(0xFFFF6A2B);
const ink = Color(0xFF202124);

class ForeraApp extends StatelessWidget {
  const ForeraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'فوريرا', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: orange), scaffoldBackgroundColor: const Color(0xFFF8F7F4)),
    home: const RequestHome(),
  );
}

class RequestHome extends StatefulWidget {
  const RequestHome({super.key});
  @override
  State<RequestHome> createState() => _RequestHomeState();
}

class _RequestHomeState extends State<RequestHome> {
  final request = TextEditingController();
  final source = TextEditingController();
  final destination = TextEditingController();
  final cap = TextEditingController();
  bool submitted = false;
  @override
  void dispose() { request.dispose(); source.dispose(); destination.dispose(); cap.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    appBar: AppBar(title: const Text('فوريرا', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))]),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(24)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('اطلب أي حاجة..', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
        SizedBox(height: 8), Text('مندوب فوريرا يشتريها أو يستلمها ويوصلها لحد عندك.', style: TextStyle(color: Colors.white70, height: 1.5)),
      ])),
      const SizedBox(height: 22),
      const Text('اكتب طلبك بالتفصيل', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      TextField(controller: request, minLines: 4, maxLines: 6, decoration: field('مثال: عايز ٢ كيلو بطاطس ورغيفين عيش من أقرب محل…', Icons.edit_note)),
      const SizedBox(height: 14),
      TextField(controller: source, decoration: field('المحل أو المكان المفضل (اختياري)', Icons.store_outlined)),
      const SizedBox(height: 14),
      TextField(controller: destination, decoration: field('عنوان التوصيل', Icons.location_on_outlined)),
      const SizedBox(height: 14),
      TextField(controller: cap, keyboardType: TextInputType.number, decoration: field('حد أقصى لثمن المشتريات — اختياري', Icons.payments_outlined)),
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFFFFE8DC), borderRadius: BorderRadius.circular(18)), child: const Text('💡 ثمن المشتريات منفصل عن رسوم خدمة وتوصيل فوريرا. المندوب يرفع الفاتورة، وأي تجاوز للحد الذي تحدده يحتاج موافقتك.', style: TextStyle(height: 1.55))),
      const SizedBox(height: 18),
      FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: orange, padding: const EdgeInsets.symmetric(vertical: 17)), onPressed: () {
        if (request.text.trim().isEmpty || destination.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب طلبك وعنوان التوصيل أولاً'))); return; }
        setState(() => submitted = true);
      }, icon: const Icon(Icons.send), label: const Text('اطلب مندوب', style: TextStyle(fontWeight: FontWeight.bold))),
      if (submitted) ...[const SizedBox(height: 14), const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('تم تجهيز الطلب في النموذج التجريبي. الإرسال الفعلي واستقبال المندوبين يحتاجان ربط قاعدة البيانات والخدمات الخلفية.', style: TextStyle(height: 1.5))))],
      const SizedBox(height: 26), const Text('رحلة الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 10),
      const Wrap(spacing: 8, runSpacing: 8, children: [StatusChip('بانتظار مندوب'), StatusChip('تم القبول'), StatusChip('شراء / استلام'), StatusChip('في الطريق'), StatusChip('تم التسليم')]),
    ]),
  ));
  InputDecoration field(String hint, IconData icon) => InputDecoration(hintText: hint, prefixIcon: Icon(icon), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), contentPadding: const EdgeInsets.all(16));
}

class StatusChip extends StatelessWidget {
  final String label; const StatusChip(this.label, {super.key});
  @override
  Widget build(BuildContext context) => Chip(avatar: const Icon(Icons.circle, size: 9, color: orange), label: Text(label), backgroundColor: Colors.white);
}
