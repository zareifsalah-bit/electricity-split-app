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
    home: const RoleGate(),
  );
}

class RoleGate extends StatefulWidget {
  const RoleGate({super.key});
  @override
  State<RoleGate> createState() => _RoleGateState();
}
class _RoleGateState extends State<RoleGate> {
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(width: 82,height: 82,decoration: BoxDecoration(color: orange,borderRadius: BorderRadius.circular(26)),child: const Icon(Icons.delivery_dining,color: Colors.white,size: 50)),
      const SizedBox(height: 18), const Text('FORERA | فوريرا',style: TextStyle(fontSize: 27,fontWeight: FontWeight.w900,color: ink)),
      const SizedBox(height: 8), const Text('اختار طريقة الدخول',style: TextStyle(color: Colors.black54,fontSize: 16)),
      const SizedBox(height: 30),
      RoleCard(icon: Icons.shopping_bag_outlined,title: 'الدخول كعميل',subtitle: 'اكتب طلبك وتابع المندوب حتى التسليم',onTap: ()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthScreen(role:'customer')))),
      const SizedBox(height: 14),
      RoleCard(icon: Icons.delivery_dining,title: 'التسجيل / الدخول كمندوب',subtitle: 'استقبل الطلبات القريبة ونفّذها واربح',onTap: ()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthScreen(role:'courier')))),
      const SizedBox(height: 20), const Text('التسجيل الفعلي والتحقق من الهوية سيتم ربطهما بالخلفية.',textAlign: TextAlign.center,style: TextStyle(color: Colors.black45,fontSize: 12)),
    ])))),
  ));
}

class RoleCard extends StatelessWidget {
  final IconData icon; final String title,subtitle; final VoidCallback onTap;
  const RoleCard({super.key,required this.icon,required this.title,required this.subtitle,required this.onTap});
  @override
  Widget build(BuildContext context)=>Card(color: Colors.white,elevation: 0,shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),side: const BorderSide(color: Color(0xFFE9E6E1))),child: InkWell(borderRadius: BorderRadius.circular(20),onTap:onTap,child: Padding(padding: const EdgeInsets.all(20),child: Row(children:[Icon(icon,color:orange,size:38),const SizedBox(width:16),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:Colors.black54,height:1.4))])),const Icon(Icons.arrow_forward_ios,size:16)]))));
}

class AuthScreen extends StatefulWidget {
  final String role;
  const AuthScreen({super.key, required this.role});
  @override State<AuthScreen> createState() => _AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen> {
  bool login = false;
  final name = TextEditingController(), phone = TextEditingController(), email = TextEditingController(), password = TextEditingController(), nationalId = TextEditingController();
  @override void dispose(){name.dispose();phone.dispose();email.dispose();password.dispose();nationalId.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final courier = widget.role == 'courier';
    return Directionality(textDirection:TextDirection.rtl,child:Scaffold(
      appBar:AppBar(title:Text(courier?'حساب المندوب':'حساب العميل')),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        Text(login?'تسجيل الدخول':'إنشاء حساب ${courier?'مندوب':'عميل'}',style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),Text(courier?'بيانات المندوب لاستقبال وتنفيذ الطلبات':'سجّل بياناتك لطلب احتياجاتك بسهولة',style:const TextStyle(color:Colors.black54)),
        const SizedBox(height:20),
        if(!login) TextField(controller:name,decoration:field('الاسم بالكامل',Icons.person_outline)),
        if(!login) const SizedBox(height:12),
        TextField(controller:phone,keyboardType:TextInputType.phone,decoration:field('رقم الموبايل',Icons.phone_android)),
        if(!courier&&!login) const SizedBox(height:12),
        if(!courier&&!login) TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:field('البريد الإلكتروني (اختياري)',Icons.email_outlined)),
        if(courier&&!login) const SizedBox(height:12),
        if(courier&&!login) TextField(controller:nationalId,keyboardType:TextInputType.number,decoration:field('رقم بطاقة الرقم القومي',Icons.badge_outlined)),
        const SizedBox(height:12),
        TextField(controller:password,obscureText:true,decoration:field('كلمة المرور',Icons.lock_outline)),
        const SizedBox(height:20),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:orange,padding:const EdgeInsets.symmetric(vertical:16)),onPressed:(){
          if(phone.text.trim().isEmpty||password.text.isEmpty||(!login&&name.text.trim().isEmpty)||(courier&&!login&&nationalId.text.trim().isEmpty)){
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('يرجى استكمال البيانات المطلوبة')));return;
          }
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('واجهة تجريبية: تفعيل الحساب يتطلب ربط خدمة التسجيل والتحقق.')));
        },child:Text(login?'دخول':'إنشاء الحساب')),
        TextButton(onPressed:()=>setState(()=>login=!login),child:Text(login?'ليس لديك حساب؟ إنشاء حساب جديد':'لديك حساب بالفعل؟ تسجيل الدخول')),
        if(courier&&!login) const Text('سيُطلب استكمال مستندات التحقق ومراجعة الإدارة قبل تفعيل استقبال الطلبات.',style:TextStyle(color:Colors.black54,height:1.5),textAlign:TextAlign.center),
      ]),
    ));
  }
}

class CustomerHome extends StatefulWidget { const CustomerHome({super.key}); @override State<CustomerHome> createState()=>_CustomerHomeState(); }
class _CustomerHomeState extends State<CustomerHome>{
 final request=TextEditingController(),source=TextEditingController(),destination=TextEditingController(),cap=TextEditingController(); bool submitted=false;
 @override void dispose(){request.dispose();source.dispose();destination.dispose();cap.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('واجهة العميل')),body:ListView(padding:const EdgeInsets.all(18),children:[
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(24)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('اطلب أي حاجة..',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('مندوب فوريرا يشتريها أو يستلمها ويوصلها لحد عندك.',style:TextStyle(color:Colors.white70,height:1.5))])),
 const SizedBox(height:22),const Text('اكتب طلبك بالتفصيل',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),const SizedBox(height:10),
 TextField(controller:request,minLines:4,maxLines:6,decoration:field('مثال: عايز ٢ كيلو بطاطس ورغيفين عيش…',Icons.edit_note)),const SizedBox(height:14),
 TextField(controller:source,decoration:field('المحل أو المكان المفضل (اختياري)',Icons.store_outlined)),const SizedBox(height:14),
 TextField(controller:destination,decoration:field('عنوان التوصيل',Icons.location_on_outlined)),const SizedBox(height:14),
 TextField(controller:cap,keyboardType:TextInputType.number,decoration:field('حد أقصى لثمن المشتريات — اختياري',Icons.payments_outlined)),const SizedBox(height:18),
 Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:const Color(0xFFFFE8DC),borderRadius:BorderRadius.circular(18)),child:const Text('ثمن المشتريات منفصل عن رسوم خدمة فوريرا. المندوب يرفع الفاتورة، وأي تجاوز للحد يحتاج موافقتك.',style:TextStyle(height:1.55))),
 const SizedBox(height:18),FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:orange,padding:const EdgeInsets.symmetric(vertical:17)),onPressed:(){if(request.text.trim().isEmpty||destination.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اكتب طلبك وعنوان التوصيل أولاً')));return;}setState(()=>submitted=true);},icon:const Icon(Icons.send),label:const Text('اطلب مندوب')),
 if(submitted)const Padding(padding:EdgeInsets.only(top:14),child:Card(child:Padding(padding:EdgeInsets.all(16),child:Text('نموذج تجريبي: الإرسال الفعلي يحتاج ربط الخدمات الخلفية.')))),
 ])));
}
InputDecoration field(String hint,IconData icon)=>InputDecoration(hintText:hint,prefixIcon:Icon(icon),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),contentPadding:const EdgeInsets.all(16));

class CourierHome extends StatelessWidget { const CourierHome({super.key}); @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('واجهة المندوب')),body:ListView(padding:const EdgeInsets.all(20),children:[
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('أهلاً يا مندوب فوريرا',style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('طلبات قريبة منك — اقبل الطلب المناسب ونفّذه.',style:TextStyle(color:Colors.white70))])),
 const SizedBox(height:20),const Text('الطلبات المتاحة',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),const SizedBox(height:12),
 Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Chip(label:Text('طلب تجريبي')),const Text('شراء مستلزمات من محل بقالة',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),const SizedBox(height:8),const Text('منطقة الاستلام: نطاق قريب • الوجهة تظهر بعد القبول'),const SizedBox(height:8),const Text('رسوم الخدمة للمندوب: تُحدد حسب سياسة التشغيل'),const SizedBox(height:14),FilledButton(onPressed:(){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('قبول الطلب غير مفعل قبل ربط قاعدة البيانات.')));},child:const Text('قبول الطلب'))]))),
 const SizedBox(height:14),const Text('بعد القبول: شراء / استلام → رفع الفاتورة → في الطريق → تم التسليم',style:TextStyle(height:1.5,color:Colors.black54))
 ])));
}
