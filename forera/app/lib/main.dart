import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const orange = Color(0xFFFF6A2B);
const ink = Color(0xFF202124);
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get supabaseReady => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseReady) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  }
  runApp(const ForeraApp());
}

class ForeraApp extends StatelessWidget {
  const ForeraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'فوريرا', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: orange), scaffoldBackgroundColor: const Color(0xFFF8F7F4)),
    home: const RoleGate(),
  );
}

class RoleGate extends StatelessWidget {
  const RoleGate({super.key});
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
      const SizedBox(height: 20), Text(supabaseReady?'التسجيل والطلبات متصلان بالخدمة.':'نسخة معاينة: أضف إعدادات Supabase لتفعيل الحسابات والطلبات.',textAlign: TextAlign.center,style: const TextStyle(color: Colors.black45,fontSize: 12)),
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
  bool login = false, waitingForOtp = false, busy = false, phoneMatchesId = false;
  PlatformFile? idFrontFile, idBackFile, criminalRecordFile;
  final name = TextEditingController(), phone = TextEditingController(), email = TextEditingController(), password = TextEditingController(), nationalId = TextEditingController(), otp = TextEditingController();
  @override void dispose(){name.dispose();phone.dispose();email.dispose();password.dispose();nationalId.dispose();otp.dispose();super.dispose();}

  Future<void> pickDocument(String kind) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg','jpeg','png','pdf'], withData: true);
    if (result == null || result.files.single.bytes == null) return;
    setState(() {
      final file = result.files.single;
      if (kind == 'id_front') idFrontFile = file;
      if (kind == 'id_back') idBackFile = file;
      if (kind == 'criminal_record') criminalRecordFile = file;
    });
  }

  Future<void> uploadCourierDocuments() async {
    if (widget.role != 'courier') return;
    final docs = <String,PlatformFile>{
      'national_id_front': idFrontFile!,
      'national_id_back': idBackFile!,
      'criminal_record': criminalRecordFile!,
    };
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser!.id;
    for (final entry in docs.entries) {
      final file = entry.value;
      final extension = (file.extension ?? 'bin').toLowerCase();
      final path = '$userId/${entry.key}_${DateTime.now().microsecondsSinceEpoch}.$extension';
      await client.storage.from('courier-verification').uploadBinary(
        path, file.bytes!, fileOptions: FileOptions(contentType: (file.extension?.toLowerCase() == 'pdf' ? 'application/pdf' : file.extension?.toLowerCase() == 'png' ? 'image/png' : 'image/jpeg')),
      );
      await client.from('courier_documents').insert({
        'courier_id': userId, 'document_type': entry.key, 'storage_path': path,
      });
    }
  }

  Future<void> submit() async {
    if (!supabaseReady) { showMessage('الخدمة غير مفعلة بعد. يلزم إعداد مشروع Supabase أولاً.'); return; }
    if (busy) return;
    if (phone.text.trim().isEmpty || password.text.isEmpty || (!login && name.text.trim().isEmpty) || (widget.role=='courier' && !login && (nationalId.text.trim().length != 14 || !phoneMatchesId || idFrontFile == null || idBackFile == null || criminalRecordFile == null))) {
      showMessage('يرجى استكمال البيانات المطلوبة'); return;
    }
    setState(()=>busy=true);
    try {
      final auth = Supabase.instance.client.auth;
      if (waitingForOtp) {
        await auth.verifyOTP(phone:phone.text.trim(),token:otp.text.trim(),type:OtpType.sms);
        await uploadCourierDocuments();
        await enterApp();
      } else if (login) {
        await auth.signInWithPassword(phone:phone.text.trim(),password:password.text);
        await enterApp();
      } else {
        final result = await auth.signUp(
          phone:phone.text.trim(), password:password.text,
          data:{'full_name':name.text.trim(),'account_type':widget.role,'email':email.text.trim(),'national_id_last4':widget.role=='courier'?nationalId.text.trim().substring(nationalId.text.trim().length-4):''},
        );
        if (result.session != null) { await uploadCourierDocuments(); await enterApp(); }
        else { setState(()=>waitingForOtp=true); showMessage('أرسلنا رمز تحقق إلى رقم هاتفك. أدخل الرمز لإكمال التسجيل.'); }
      }
    } on AuthException catch(e) { showMessage(e.message); }
      catch(e) { showMessage('تعذر إكمال العملية: $e'); }
    finally { if(mounted) setState(()=>busy=false); }
  }

  Future<void> enterApp() async {
    final client=Supabase.instance.client;
    final user=client.auth.currentUser;
    if(user==null) throw Exception('لم يتم إنشاء جلسة دخول.');
    final profile=await client.from('profiles').select('role').eq('id',user.id).maybeSingle();
    final actualRole=profile?['role']?.toString();
    if(actualRole!=widget.role) { await client.auth.signOut(); throw Exception('هذا الحساب مسجل بصفة مختلفة. اختر نوع الحساب الصحيح.'); }
    if(!mounted)return;
    Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>actualRole=='courier'?const CourierHome():const CustomerHome()));
  }
  Widget documentPickerRow(String label, PlatformFile? file, VoidCallback onPick) => ListTile(contentPadding:EdgeInsets.zero, title:Text(label,style:const TextStyle(fontSize:14)), subtitle:Text(file?.name ?? 'لم يتم اختيار ملف',maxLines:1,overflow:TextOverflow.ellipsis), trailing:IconButton(onPressed:onPick,icon:const Icon(Icons.upload_file,color:orange)));
  void showMessage(String message){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));}
  @override Widget build(BuildContext context) {
    final courier=widget.role=='courier';
    return Directionality(textDirection:TextDirection.rtl,child:Scaffold(
      appBar:AppBar(title:Text(courier?'حساب المندوب':'حساب العميل')),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        Text(waitingForOtp?'تأكيد رقم الموبايل':login?'تسجيل الدخول':'إنشاء حساب ${courier?'مندوب':'عميل'}',style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),Text(courier?'بيانات المندوب لاستقبال وتنفيذ الطلبات':'سجّل بياناتك لطلب احتياجاتك بسهولة',style:const TextStyle(color:Colors.black54)),
        const SizedBox(height:20),
        if(!login&&!waitingForOtp) TextField(controller:name,decoration:field('الاسم بالكامل',Icons.person_outline)),
        if(!login&&!waitingForOtp) const SizedBox(height:12),
        if(!waitingForOtp) TextField(controller:phone,keyboardType:TextInputType.phone,decoration:field('رقم الموبايل مع مفتاح الدولة',Icons.phone_android)),
        if(!courier&&!login&&!waitingForOtp) const SizedBox(height:12),
        if(!courier&&!login&&!waitingForOtp) TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:field('البريد الإلكتروني (اختياري)',Icons.email_outlined)),
        if(courier&&!login&&!waitingForOtp) const SizedBox(height:12),
        if(courier&&!login&&!waitingForOtp) TextField(controller:nationalId,keyboardType:TextInputType.number,maxLength:14,decoration:field('رقم بطاقة الرقم القومي (14 رقمًا)',Icons.badge_outlined)),
        if(courier&&!login&&!waitingForOtp) const SizedBox(height:8),
        if(courier&&!login&&!waitingForOtp) CheckboxListTile(value:phoneMatchesId,onChanged:(v)=>setState(()=>phoneMatchesId=v??false),contentPadding:EdgeInsets.zero,title:const Text('أقر أن رقم الهاتف مسجل باسمي ومطابق لبيانات هويتي'),controlAffinity:ListTileControlAffinity.leading),
        if(courier&&!login&&!waitingForOtp) documentPickerRow('صورة بطاقة الرقم القومي — الوجه الأمامي',idFrontFile,()=>pickDocument('id_front')),
        if(courier&&!login&&!waitingForOtp) documentPickerRow('صورة بطاقة الرقم القومي — الوجه الخلفي',idBackFile,()=>pickDocument('id_back')),
        if(courier&&!login&&!waitingForOtp) documentPickerRow('صحيفة الحالة الجنائية (فيش وتشبيه)',criminalRecordFile,()=>pickDocument('criminal_record')),
        if(!waitingForOtp) const SizedBox(height:12),
        if(!waitingForOtp) TextField(controller:password,obscureText:true,decoration:field('كلمة المرور',Icons.lock_outline)),
        if(waitingForOtp) TextField(controller:otp,keyboardType:TextInputType.number,maxLength:6,decoration:field('رمز التحقق SMS',Icons.sms_outlined)),
        const SizedBox(height:20),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:orange,padding:const EdgeInsets.symmetric(vertical:16)),onPressed:busy?null:submit,child:Text(busy?'جارٍ التنفيذ…':waitingForOtp?'تأكيد الرمز':login?'دخول':'إنشاء الحساب')),
        if(!waitingForOtp) TextButton(onPressed:()=>setState(()=>login=!login),child:Text(login?'ليس لديك حساب؟ إنشاء حساب جديد':'لديك حساب بالفعل؟ تسجيل الدخول')),
        if(courier&&!login&&!waitingForOtp) const Text('سيظل حساب المندوب قيد المراجعة ولن يستقبل طلبات قبل اعتماد الإدارة واستكمال مستندات التحقق.',style:TextStyle(color:Colors.black54,height:1.5),textAlign:TextAlign.center),
      ]),
    ));
  }
}

class CustomerHome extends StatefulWidget { const CustomerHome({super.key}); @override State<CustomerHome> createState()=>_CustomerHomeState(); }
class _CustomerHomeState extends State<CustomerHome>{
 final request=TextEditingController(),source=TextEditingController(),destination=TextEditingController(),cap=TextEditingController(); bool busy=false;
 @override void dispose(){request.dispose();source.dispose();destination.dispose();cap.dispose();super.dispose();}
 Future<void> createRequest() async {
  if(request.text.trim().length<5||destination.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اكتب تفاصيل الطلب وعنوان التوصيل أولاً')));return;}
  if(!supabaseReady){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('ربط قاعدة البيانات غير مفعل بعد.')));return;}
  setState(()=>busy=true);
  try {
   final user=Supabase.instance.client.auth.currentUser!;
   final parsedCap=cap.text.trim().isEmpty?null:double.tryParse(cap.text.trim());
   if(cap.text.trim().isNotEmpty&&parsedCap==null) throw Exception('اكتب حد المشتريات كرقم صحيح.');
   await Supabase.instance.client.from('delivery_requests').insert({
    'customer_id':user.id,'description':request.text.trim(),'preferred_source':source.text.trim().isEmpty?null:source.text.trim(),
    'dropoff_address':destination.text.trim(),'authorized_spend_cap':parsedCap,'service_fee':0,'state':'open'
   });
   request.clear();source.clear();destination.clear();cap.clear();
   if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم تسجيل طلبك بنجاح، وسيظهر للمندوبين المعتمدين.')));
  } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر إرسال الطلب: $e')));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('واجهة العميل'),actions:[IconButton(onPressed:()=>Supabase.instance.client.auth.signOut().then((_){if(mounted)Navigator.popUntil(context,(r)=>r.isFirst);}),icon:const Icon(Icons.logout))]),body:ListView(padding:const EdgeInsets.all(18),children:[
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(24)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('اطلب أي حاجة..',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('مندوب فوريرا يشتريها أو يستلمها ويوصلها لحد عندك.',style:TextStyle(color:Colors.white70,height:1.5))])),
 const SizedBox(height:22),const Text('اكتب طلبك بالتفصيل',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),const SizedBox(height:10),
 TextField(controller:request,minLines:4,maxLines:6,decoration:field('مثال: عايز ٢ كيلو بطاطس ورغيفين عيش…',Icons.edit_note)),const SizedBox(height:14),
 TextField(controller:source,decoration:field('المحل أو المكان المفضل (اختياري)',Icons.store_outlined)),const SizedBox(height:14),
 TextField(controller:destination,decoration:field('عنوان التوصيل',Icons.location_on_outlined)),const SizedBox(height:14),
 TextField(controller:cap,keyboardType:TextInputType.number,decoration:field('حد أقصى لثمن المشتريات — اختياري',Icons.payments_outlined)),const SizedBox(height:18),
 Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:const Color(0xFFFFE8DC),borderRadius:BorderRadius.circular(18)),child:const Text('ثمن المشتريات منفصل عن رسوم خدمة فوريرا. المندوب يرفع الفاتورة، وأي تجاوز للحد يحتاج موافقتك.',style:TextStyle(height:1.55))),
 const SizedBox(height:18),FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:orange,padding:const EdgeInsets.symmetric(vertical:17)),onPressed:busy?null:createRequest,icon:const Icon(Icons.send),label:Text(busy?'جارٍ إرسال الطلب…':'اطلب مندوب')),
 ])));
}

class CourierHome extends StatefulWidget { const CourierHome({super.key}); @override State<CourierHome> createState()=>_CourierHomeState(); }
class _CourierHomeState extends State<CourierHome>{
 bool online=false,busy=false; List<dynamic> jobs=[]; String? notice;
 Future<void> loadJobs() async {
  if(!supabaseReady)return;
  try { final result=await Supabase.instance.client.rpc('list_open_requests'); if(mounted)setState(()=>jobs=result as List<dynamic>); }
  catch(e){if(mounted)setState(()=>notice='تعذر تحميل الطلبات: $e');}
 }
 Future<void> toggleOnline(bool value) async {
  try {await Supabase.instance.client.rpc('set_courier_online',params:{'p_online':value});setState(()=>online=value);if(value)await loadJobs();}
  catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('لا يمكن تفعيل الحالة: $e')));}
 }
 Future<void> accept(String id) async {
  try {final ok=await Supabase.instance.client.rpc('accept_delivery_request',params:{'p_request_id':id});if(ok==true){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم قبول الطلب.')));await loadJobs();}else{ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('سبق مندوب آخر وقبل الطلب.')));await loadJobs();}}
  catch(e){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر قبول الطلب: $e')));}
 }
 @override void initState(){super.initState();loadJobs();}
 @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('واجهة المندوب'),actions:[IconButton(onPressed:()=>Supabase.instance.client.auth.signOut().then((_){if(mounted)Navigator.popUntil(context,(r)=>r.isFirst);}),icon:const Icon(Icons.logout))]),body:ListView(padding:const EdgeInsets.all(20),children:[
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:ink,borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('أهلاً يا مندوب فوريرا',style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('فعّل الظهور لتشاهد الطلبات القريبة وتقبل المناسب لك.',style:TextStyle(color:Colors.white70))])),
 SwitchListTile(value:online,title:const Text('متاح لاستقبال الطلبات'),subtitle:const Text('التفعيل للمندوبين المعتمدين فقط'),activeThumbColor:orange,onChanged:toggleOnline),
 Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[const Text('الطلبات المتاحة',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),IconButton(onPressed:loadJobs,icon:const Icon(Icons.refresh))]),
 if(notice!=null)Text(notice!,style:const TextStyle(color:Colors.red)),
 if(!online)const Text('فعّل حالتك لتظهر لك الطلبات المتاحة.',style:TextStyle(color:Colors.black54)),
 if(online&&jobs.isEmpty)const Text('لا توجد طلبات متاحة حاليًا.',style:TextStyle(color:Colors.black54)),
 ...jobs.map((j){final item=j as Map<String,dynamic>;return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text(item['description']?.toString()??'',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
 if(item['preferred_source']!=null)Text('المكان المفضل: ${item['preferred_source']}'),
 Text('منطقة التوصيل: ${item['zone_name']??'تظهر تفاصيل العنوان بعد القبول'}'),
 const SizedBox(height:12),FilledButton(onPressed:()=>accept(item['id'].toString()),child:const Text('قبول الطلب'))
 ])));}),
 const SizedBox(height:14),const Text('بعد القبول: شراء / استلام → رفع الفاتورة → في الطريق → تم التسليم',style:TextStyle(height:1.5,color:Colors.black54))
 ])));
}

InputDecoration field(String hint,IconData icon)=>InputDecoration(hintText:hint,prefixIcon:Icon(icon),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),contentPadding:const EdgeInsets.all(16));
