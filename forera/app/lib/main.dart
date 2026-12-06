import 'package:flutter/material.dart';

void main() => runApp(const ForeraApp());

const brand = Color(0xFFFF6A2B);
const ink = Color(0xFF202124);
const paper = Color(0xFFF7F6F3);

class ForeraApp extends StatelessWidget {
  const ForeraApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FORERA | فوريرا',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: paper,
          colorScheme: ColorScheme.fromSeed(seedColor: brand, primary: brand),
          fontFamily: 'Arial',
        ),
        home: const CustomerHome(),
      );
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int selected = 0;
  final categories = const [
    ('🍔', 'مطاعم'), ('🛒', 'سوبر ماركت'), ('🥤', 'مشروبات'),
    ('💊', 'صيدليات'), ('🎁', 'طلبات متنوعة')
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: (i) => setState(() => selected = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'طلباتي'),
            NavigationDestination(icon: Icon(Icons.favorite_border), label: 'المفضلة'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'حسابي'),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(children: [
                Container(width: 46, height: 46,
                  decoration: BoxDecoration(color: brand, borderRadius: BorderRadius.circular(15)),
                  child: const Icon(Icons.delivery_dining, color: Colors.white, size: 29)),
                const SizedBox(width: 10),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('FORERA', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: ink)),
                  Text('فوريرا • طلبك لحد بابك', style: TextStyle(fontSize: 12, color: Colors.black54)),
                ]),
                const Spacer(),
                IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded)),
              ]),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('أهلاً بيك في فوريرا 👋', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 7),
                  const Text('كل اللي تحتاجه.. يوصلك بسهولة', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'بتدور على إيه النهارده؟',
                      prefixIcon: const Icon(Icons.search),
                      filled: true, fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              const _SectionTitle(title: 'اطلب حسب النوع', subtitle: 'اختار اللي محتاجه'),
              const SizedBox(height: 12),
              SizedBox(height: 106, child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => Container(
                  width: 100, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECEAE6))),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(categories[i].$1, style: const TextStyle(fontSize: 28)),
                    const SizedBox(height: 8),
                    Text(categories[i].$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
              )),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFFFFE6D9), borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('مشوار طلبك علينا', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: ink)),
                    SizedBox(height: 5),
                    Text('اطلب من مكانك وخليك مرتاح', style: TextStyle(color: ink)),
                  ])),
                  const Icon(Icons.delivery_dining, size: 66, color: brand),
                ]),
              ),
              const SizedBox(height: 24),
              const _SectionTitle(title: 'قريبًا على فوريرا', subtitle: 'أماكنك المفضلة في مكان واحد'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: const Column(children: [
                  Icon(Icons.storefront_outlined, size: 42, color: brand),
                  SizedBox(height: 10),
                  Text('هنعرض المتاجر المتاحة في منطقتك هنا', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('بعد تحديد عنوان التوصيل وتفعيل المتاجر', style: TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionTitle({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ])),
    const Icon(Icons.arrow_back_ios_new, size: 15, color: Colors.black45),
  ]);
}
