import 'package:flutter/material.dart';              
import 'package:sizer/sizer.dart';                   
import 'package:cloud_firestore/cloud_firestore.dart';                                                                    
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';                                                                          
import 'package:aksab_driver/services/akedly_auth_service.dart';
import '../core/app_links.dart';
import '../services/auth_error_messages.dart';

class RegisterScreen extends StatefulWidget {          
  const RegisterScreen({super.key});                                                                                        
  @override                                                                            
  _RegisterScreenState createState() => _RegisterScreenState();                                                              
}                                                                                            

class _RegisterScreenState extends State<RegisterScreen> {                                                                  
  final _formKey = GlobalKey<FormState>();

  // ✅ تعديل: الافتراضي null لإجبار المستخدم على الاختيار
  String _selectedRole = 'free_driver';                
  String? _vehicleConfig; 

  bool _isLoading = false;
  String? _regTxId;
  bool _obscurePassword = true;                        
  bool _obscureConfirmPassword = true;                 
  bool _privacyAccepted = false;                                                                                              
  final TextEditingController _nameController = TextEditingController();                                                    
  final TextEditingController _phoneController = TextEditingController();                                                    
  final TextEditingController _addressController = TextEditingController();                                                 
  final TextEditingController _referralController = TextEditingController();
  final AkedlyAuthService _authService = AkedlyAuthService();

  Future<void> _launchPrivacyPolicy() async {
    final Uri url = Uri.parse(AppLinks.privacyPolicy);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      _showMsg("تعذر فتح الرابط حالياً");
    }
  }

  Future<void> _handleRegister() async {                 
    if (!_formKey.currentState!.validate()) return;
                                                           
    // ✅ التحقق من اختيار المركبة للمندوب الحر
    if (_selectedRole == 'free_driver' && _vehicleConfig == null) {
      _showMsg("❌ يرجى اختيار نوع المركبة أولاً");
      return;
    }

    if (!_privacyAccepted) {
      _showMsg("يجب الموافقة على سياسة الخصوصية أولاً");                                                                         
      return;                                                                            
    }
                                                           
    setState(() => _isLoading = true);
    try {
      String currentActiveCampaignId = 'default_launch';                                                                        
      try {                                                                                
        DocumentSnapshot campaignConfig = await FirebaseFirestore.instance                                             
            .collection('appSettings')                                                           
            .doc('referralConfig')                                                               
            .get();                                                                                
        if (campaignConfig.exists) {                           
          currentActiveCampaignId = campaignConfig.get('activeCampaignId') ?? 'default_launch';                   
        }                                                                                  
      } catch (e) {                                                                        
        print("Error fetching active campaign: $e");       
      }
                                                           
      // OTP-first registration: verify the number now, then create a UID-keyed
      // pending doc server-side. Vehicle/referral ride along for the admin
      // review; approval keeps the same UID with no later migration.
      final profile = AkedlyAuthService.buildRequestProfile(
        role: _selectedRole,
        fullname: _nameController.text.trim(),
        address: _addressController.text.trim(),
        vehicleConfig: _vehicleConfig,
        referredBy: _referralController.text,
        appliedCampaignId: currentActiveCampaignId,
      );
      final regRes = await _authService.registerSend(
        _phoneController.text.trim(),
        _selectedRole,
      );
      if (!regRes.isSuccess) {
        _showMsg(regRes.message ?? '❌ فشل إرسال كود التحقق');
        return;
      }
      final String txId = regRes.data ?? '';
      if (txId.isEmpty) {
        _showMsg('❌ تعذّر بدء التحقق');
        return;
      }
      _regTxId = txId;
      if (!mounted) return;
      _showRegisterOTPDialog(_phoneController.text.trim(), profile);
    } on RegisterException catch (e) {
      // رسائل مفهومة حسب كود الاستجابة الفعلي (400/403/404/409/410/429) دون تفاصيل داخلية.
      _showMsg('❌ ${AuthErrorMessages.registerMessage(e.statusCode)}');
    } finally {                                                                            
      if (mounted) setState(() => _isLoading = false);                                                                       
    }                                                                                  
  }

  @override                                                            
  Widget build(BuildContext context) {
    return Scaffold(                                                                       
      backgroundColor: Colors.grey[50],                     
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : Stack(                                                                   
              children: [                                                                            
                Container(
                  height: 28.h,
                  decoration: BoxDecoration(                               gradient: LinearGradient(                               colors: [Colors.orange[900]!, Colors.orange[700]!],                                                                                      begin: Alignment.topRight,                           end: Alignment.bottomLeft,                         ),                                                                                  borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(80)),
                  ),                                                 
                ),                                                                   
                SafeArea(
                  child: SingleChildScrollView(                          padding: EdgeInsets.symmetric(horizontal: 6.w),                                                                         child: Form(                                                                           key: _formKey,
                      child: Column(                                                                         children: [                                                                           SizedBox(height: 3.h),                                                              _buildAppLogo(),                                                             SizedBox(height: 2.h),
                          _buildHeaderCard(),                                                                  SizedBox(height: 4.h),                                                              _buildInputSection(),                                                               SizedBox(height: 4.h),                                                              _buildRoleSelection(),                                                               if (_selectedRole == 'free_driver') ...[                                                                                                     _buildVehiclePicker(),                                                              SizedBox(height: 2.h),                                                              _buildReferralField(),
                          ],                                                                  SizedBox(height: 3.h),                                                              _buildPrivacyCheckbox(),                                                             SizedBox(height: 2.h),                                                              _buildSubmitButton(),                                                               SizedBox(height: 4.h),                                                             ],                                                                 ),                                                                 ),
                  ),                                                 
                ),                                                                   
                Positioned(                                                                            top: 5.h,
                  right: 2.w,                                                                          child: Navigator.canPop(context) ? const BackButton(color: Colors.white) : const SizedBox(),
                ),                                                                 
              ],                                                                 
            ),                                                                          
    );                                                                                 
  }

  Widget _buildAppLogo() {                               return Center(
      child: Container(                                                                     height: 12.h,
        width: 12.h,                                                                         decoration: BoxDecoration(                                                             color: Colors.white,                                                                 shape: BoxShape.circle,                                                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)],           ),                                                                                  child: Icon(Icons.delivery_dining_rounded, size: 55.sp, color: Colors.orange[900]),                     ),                                                                 );                                                                 }

  Widget _buildHeaderCard() {                             return Column(                                                                         children: [                                                                           Text("انضم لعائلة أكسب", style: TextStyle(fontSize: 25.sp, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'Cairo')),                            Text("سجل بياناتك للبدء في إدارة العهدة", style: TextStyle(fontSize: 13.sp, color: Colors.white.withOpacity(0.9), fontFamily: 'Cairo')),                     ],                                                                 );                                                                 }

  Widget _buildInputSection() {                          return Container(                                                                     padding: EdgeInsets.all(6.w),                                                        decoration: BoxDecoration(                                                             color: Colors.white,                                                                 borderRadius: BorderRadius.circular(30),             boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20)],                           ),                                                                                  child: Column(                                                                         children: [                                                                           _buildField(_nameController, "الاسم بالكامل", Icons.person_outline),                                                                     _buildField(_phoneController, "رقم الهاتف للدخول", Icons.phone_android_outlined, type: TextInputType.phone),                                                                                                                 _buildField(_addressController, "العنوان الحالي", Icons.location_on_outlined),                                                                          ],                                                                 ),                                                                 );                                                                 }

  Widget _buildRoleSelection() {
    return Column(                                                                         crossAxisAlignment: CrossAxisAlignment.start,        children: [                                                                           Padding(                                                                              padding: EdgeInsets.only(right: 2.w, bottom: 1.5.h),                                                                     child: Text("حدد نوع الانضمام", style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold, fontFamily: 'Cairo', color: Colors.orange[900])),             ),
        _roleCard("مندوب حر (صاحب مركبة)", "free_driver", Icons.moped_rounded),
        _roleCard("مندوب تحصيل (موظف شركة)", "delivery_rep", Icons.business_center_outlined),                     _roleCard("مشرف ميداني (Supervisor)", "delivery_supervisor", Icons.supervised_user_circle_outlined),                                                                                                                          _roleCard("مدير نظام (Manager)", "delivery_manager", Icons.admin_panel_settings_outlined),               ],                                                                 );                                                                 }

  Widget _roleCard(String title, String value, IconData icon) {                                                              bool isSelected = _selectedRole == value;            return GestureDetector(                                                                onTap: () => setState(() => _selectedRole = value),                                                                                                     child: AnimatedContainer(                                                              duration: const Duration(milliseconds: 300),         margin: EdgeInsets.only(bottom: 1.5.h),              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.2.h),                                                                                   decoration: BoxDecoration(
          color: isSelected ? Colors.orange[50] : Colors.white,                                                                    borderRadius: BorderRadius.circular(25),             border: Border.all(color: isSelected ? Colors.orange[900]! : Colors.grey[200]!, width: 2),               ),
        child: Row(                                                                            children: [                                                                           Icon(icon, color: isSelected ? Colors.orange[900] : Colors.grey, size: 24.sp),
            SizedBox(width: 4.w),                                                               Text(title, style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 14.sp)),                                                                                             const Spacer(),                                                                      if (isSelected) Icon(Icons.check_circle, color: Colors.orange[900], size: 28),                          ],                                                                 ),
      ),                                                                 );                                                                 }

  Widget _buildVehiclePicker() {                         return Container(                                                                     padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.2.h),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.grey[300]!, width: 1.5)),             child: DropdownButtonFormField<String>(                                value: _vehicleConfig,                                                               
        hint: Text("نوع المركبة", style: TextStyle(fontFamily: 'Cairo', fontSize: 14.sp, fontWeight: FontWeight.bold)),                                                                                
        style: TextStyle(fontFamily: 'Cairo', color: Colors.black, fontSize: 15.sp, fontWeight: FontWeight.bold),
        decoration: const InputDecoration(border: InputBorder.none),                                                                            
        items: const [                                                                         
          DropdownMenuItem(value: 'motorcycleConfig', child: Text("موتوسيكل")),                                                                     
          DropdownMenuItem(value: 'pickupConfig', child: Text("ربع نقل")),                                                                          
          DropdownMenuItem(value: 'jumboConfig', child: Text("جامبو / نقل ثقيل")),                                                                
        ],                                                                  
        onChanged: (val) => setState(() => _vehicleConfig = val), 
        validator: (value) => value == null ? "يرجى اختيار نوع المركبة" : null, // إجباري
      ),                                                                 );                                                                 }

  Widget _buildReferralField() {                         return Container(                                                                     margin: EdgeInsets.only(top: 2.h),                                                   padding: EdgeInsets.symmetric(horizontal: 5.w),      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.green[200]!, width: 1.5)),             child: TextFormField(                                                                  controller: _referralController,
        keyboardType: TextInputType.phone,                    style: TextStyle(fontFamily: 'Cairo', fontSize: 15.sp, fontWeight: FontWeight.bold),                       decoration: InputDecoration(                                                           labelText: "كود الإحالة (اختياري)",                                                  labelStyle: TextStyle(color: Colors.green[700], fontSize: 13.sp),                                                                   border: InputBorder.none,                                                            prefixIcon: const Icon(Icons.card_giftcard, color: Colors.green),                                        ),                                                                 ),                                                                 );
  }

  Widget _buildPrivacyCheckbox() {                       return CheckboxListTile(
      value: _privacyAccepted,                             onChanged: (v) => setState(() => _privacyAccepted = v!),                                                                  activeColor: Colors.orange[900],                      title: InkWell(                                                                        onTap: _launchPrivacyPolicy,                                                         child: Text("أوافق على سياسة الخصوصية وشروط العمل", style: TextStyle(fontFamily: 'Cairo', fontSize: 12.sp, decoration: TextDecoration.underline, fontWeight: FontWeight.bold)),                                                                    ),                                                                                   controlAffinity: ListTileControlAffinity.leading,                                                                       );                                                                 }

  Widget _buildSubmitButton() {                          return ElevatedButton(
      style: ElevatedButton.styleFrom(                               backgroundColor: _privacyAccepted ? Colors.black87 : Colors.grey,                                                                        minimumSize: Size(100.w, 8.5.h),                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        elevation: 10,                                                                     ),                                                                                  onPressed: _handleRegister,
      child: Text("إرسال طلب الانضمام", style: TextStyle(color: Colors.white, fontSize: 17.sp, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),                 );                                                                 }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {bool isPass = false, int passType = 0, TextInputType type = TextInputType.text}) {                                                                                               bool obscure = passType == 1 ? _obscurePassword : _obscureConfirmPassword;
    return Padding(                                                                        padding: EdgeInsets.only(bottom: 2.h),               child: TextFormField(                                                                  controller: ctrl,                                                                    obscureText: isPass ? obscure : false,                keyboardType: type,                                                                  textAlign: TextAlign.right,                          style: TextStyle(fontSize: 15.sp, fontFamily: 'Cairo', fontWeight: FontWeight.bold),                       decoration: InputDecoration(                                                           labelText: label,                                                                    labelStyle: TextStyle(fontSize: 13.sp, color: Colors.grey[700]),                                                                     prefixIcon: Icon(icon, color: Colors.orange[900], size: 24.sp),                                                                      suffixIcon: isPass ? IconButton(                                         icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),                                                                            onPressed: () => setState(() {                                                         if (passType == 1) _obscurePassword = !_obscurePassword;                                                                                                  else _obscureConfirmPassword = !_obscureConfirmPassword;                                                                                })) : null,                                                                    border: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey[300]!)),                                                           focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange[900]!, width: 2)),                                                                                                            ),                                                                                  // ميزة ذكية: تخطي متطلبات التحقق (Validator) لحقول الباسورد طالما يتم توليدها خلف الكواليس
                    validator: (v) {
                      if (isPass) return null; // لا تطلب إدخال الباسورد من المستخدم
                      return v!.isEmpty ? "مطلوب" : null;
                    },                                                                          
                  ),                                                                 );                                                                 }

  void _showRegisterOTPDialog(String phone, Map<String, dynamic> profile) {
    final otpController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: Text("تأكيد رقم الهاتف", textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 18.sp, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("أدخل كود التحقق المرسل إلى الرقم\n$phone", textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 13.sp, color: Colors.grey[700])),
            SizedBox(height: 3.h),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: TextStyle(letterSpacing: 6, fontSize: 22.sp, fontWeight: FontWeight.bold, color: const Color(0xFFFF5722)),
              decoration: InputDecoration(
                hintText: "------",
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _handleRegister();
              },
              child: Text("إعادة إرسال الكود", style: TextStyle(fontFamily: 'Cairo', fontSize: 13.sp, color: Colors.orange[900], fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("إلغاء", style: TextStyle(fontFamily: 'Cairo', fontSize: 14.sp, color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5722), padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 1.5.h), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () async {
                    if (!LoginScreen.isOtpSubmittable(phone, otpController.text)) return;
                    final code = otpController.text.trim();
                    final navigator = Navigator.of(context);
                    Navigator.pop(context);
                    setState(() => _isLoading = true);
                    try {
                      final result = await _authService.registerVerify(
                        transactionReqID: _regTxId!,
                        otp: code,
                        phoneNumber: phone,
                        profile: profile,
                      );
                      await FirebaseAuth.instance.signInWithCustomToken(result.customToken);
                      if (mounted) navigator.popUntil((route) => route.isFirst);
                    } on RegisterException catch (e) {
                      if (mounted) setState(() => _isLoading = false);
                      _showMsg('❌ ${AuthErrorMessages.registerMessage(e.statusCode)}');
                      if (e.statusCode == 400 && mounted) _showRegisterOTPDialog(phone, profile);
                    } catch (_) {
                      if (mounted) setState(() => _isLoading = false);
                      _showMsg('❌ تعذّر إتمام التسجيل');
                    }
                  },
                  child: Text("تأكيد", style: TextStyle(fontFamily: 'Cairo', color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMsg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m, textAlign: TextAlign.right, style: TextStyle(fontFamily: 'Cairo', fontSize: 13.sp))));
}
