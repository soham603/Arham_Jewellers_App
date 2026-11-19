import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/domain/entities/user_model.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/presentation/pages/ancillary/ancillary_page_screen.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _pincodeRegex = RegExp(r'^[1-9][0-9]{5}$');
  static final RegExp _gstRegex = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
  );

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _gstController = TextEditingController();

  bool _submitting = false;

  late final AuthController _authController = Get.isRegistered<AuthController>()
      ? Get.find<AuthController>()
      : Get.put(AuthController());

  UserModel? get _user => _authController.user;

  @override
  void initState() {
    super.initState();
    final user = _user;
    _nameController.text = user?.name ?? '';
    _emailController.text = user?.email ?? '';
    _areaController.text = user?.area ?? '';
    _cityController.text = user?.city ?? '';
    _pincodeController.text = user?.pincode ?? '';
    _gstController.text = user?.gstNumber ?? '';

    for (final controller in [
      _nameController,
      _emailController,
      _areaController,
      _cityController,
      _pincodeController,
      _gstController,
    ]) {
      controller.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _gstController.dispose();
    super.dispose();
  }

  String? _diff(String value, String? original) {
    final next = value.trim();
    final previous = (original ?? '').trim();
    return next == previous ? null : next;
  }

  String? get _gstDiff {
    final next = _gstController.text.trim().toUpperCase();
    final previous = (_user?.gstNumber ?? '').trim().toUpperCase();
    return next == previous ? null : next;
  }

  bool get _hasChanges {
    return _diff(_nameController.text, _user?.name) != null ||
        _diff(_emailController.text, _user?.email) != null ||
        _diff(_areaController.text, _user?.area) != null ||
        _diff(_cityController.text, _user?.city) != null ||
        _diff(_pincodeController.text, _user?.pincode) != null ||
        _gstDiff != null;
  }

  String? get _nameError {
    final value = _nameController.text.trim();
    if (value.isEmpty) return 'Name is required';
    if (value.length < 2) return 'Name is too short';
    return null;
  }

  String? get _emailError {
    final value = _emailController.text.trim();
    if (value.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(value)) return 'Enter a valid email';
    return null;
  }

  String? get _pincodeError {
    final value = _pincodeController.text.trim();
    if (value.isEmpty) return 'Pincode is required';
    if (!_pincodeRegex.hasMatch(value)) return 'Enter a valid 6-digit pincode';
    return null;
  }

  String? get _gstError {
    final value = _gstController.text.trim().toUpperCase();
    if (value.isEmpty) return null;
    if (!_gstRegex.hasMatch(value)) {
      return 'Enter a valid 15-character GST number';
    }
    return null;
  }

  bool get _isFormValid {
    if (_nameError != null || _emailError != null) return false;
    if (_pincodeError != null || _gstError != null) return false;
    return _hasChanges;
  }

  Future<void> _submit() async {
    if (_submitting || !_isFormValid) return;

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final success = await _authController.updateProfile(
      name: _diff(_nameController.text, _user?.name),
      email: _diff(_emailController.text, _user?.email),
      area: _diff(_areaController.text, _user?.area),
      city: _diff(_cityController.text, _user?.city),
      pincode: _diff(_pincodeController.text, _user?.pincode),
      gstNumber: _gstDiff,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.pageBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textDark,
            size: context.getResponsiveSize(5),
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: context.getResponsiveSize(4.5),
          ),
        ),
      ),
      body: user == null
          ? Center(
              child: Text(
                'Could not load your profile',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: context.getResponsiveSize(3.6),
                ),
              ),
            )
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(context.getResponsiveSize(4)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(context.getResponsiveSize(4)),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGold.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: AppColors.primaryGold,
                                  size: context.getResponsiveSize(5),
                                ),
                              ),
                              SizedBox(width: context.getResponsiveSize(3)),
                              Expanded(
                                child: Text(
                                  'Keep your contact and business details up to date.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: context.getResponsiveSize(3.4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.heightPercent(2.5)),
                          _field(
                            context,
                            controller: _nameController,
                            label: 'Full name',
                            textCapitalization: TextCapitalization.words,
                            errorText: _nameError,
                            textInputAction: TextInputAction.next,
                          ),
                          SizedBox(height: context.heightPercent(1.5)),
                          _field(
                            context,
                            controller: _emailController,
                            label: 'Email',
                            keyboardType: TextInputType.emailAddress,
                            errorText: _emailError,
                            textInputAction: TextInputAction.next,
                          ),
                          SizedBox(height: context.heightPercent(1.5)),
                          _field(
                            context,
                            controller: _areaController,
                            label: 'Area',
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                          SizedBox(height: context.heightPercent(1.5)),
                          _field(
                            context,
                            controller: _cityController,
                            label: 'City',
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                          SizedBox(height: context.heightPercent(1.5)),
                          _field(
                            context,
                            controller: _pincodeController,
                            label: 'Pincode',
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            errorText: _pincodeError,
                            textInputAction: TextInputAction.next,
                          ),
                          SizedBox(height: context.heightPercent(1.5)),
                          _field(
                            context,
                            controller: _gstController,
                            label: 'GST number (optional)',
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 15,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9A-Za-z]'),
                              ),
                            ],
                            errorText: _gstError,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                          ),
                          SizedBox(height: context.heightPercent(2.5)),
                          SizedBox(
                            width: double.infinity,
                            height: context.getResponsiveSize(12),
                            child: ElevatedButton(
                              onPressed: (_submitting || !_isFormValid)
                                  ? null
                                  : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGold,
                                disabledBackgroundColor:
                                    AppColors.primaryGold.withValues(
                                      alpha: 0.4,
                                    ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _submitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Save changes',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize:
                                            context.getResponsiveSize(3.5),
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.heightPercent(2)),
                    _managedByTeamCard(context, user),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _managedByTeamCard(BuildContext context, UserModel user) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primaryGold,
                  size: context.getResponsiveSize(5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Text(
                  'Managed by our team',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: context.getResponsiveSize(4),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1.5)),
          _readOnlyRow(context, 'Phone', user.phoneNumber),
          _readOnlyRow(context, 'State', user.state),
          _readOnlyRow(context, 'Company / party name', user.companyName),
          SizedBox(height: context.heightPercent(1.5)),
          GestureDetector(
            onTap: () => Get.to(
              () => const AncillaryPageScreen(),
              arguments: 'CONTACT',
            ),
            child: Text(
              'Contact us to change these details',
              style: TextStyle(
                color: AppColors.primaryGold,
                fontWeight: FontWeight.w600,
                fontSize: context.getResponsiveSize(3.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _readOnlyRow(BuildContext context, String label, String? value) {
    final displayValue =
        (value == null || value.trim().isEmpty) ? '—' : value.trim();

    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(1)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.getResponsiveSize(34),
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: context.getResponsiveSize(3.2),
              ),
            ),
          ),
          Expanded(
            child: Text(
              displayValue,
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w600,
                fontSize: context.getResponsiveSize(3.4),
              ),
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            color: AppColors.textMuted,
            size: context.getResponsiveSize(3.6),
          ),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputType? keyboardType,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      style: TextStyle(
        fontSize: context.getResponsiveSize(3.5).clamp(14.0, 28.0),
        color: AppColors.textDark,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        counterText: '',
        filled: true,
        fillColor: AppColors.inputFill,
        labelStyle: TextStyle(
          fontSize: context.getResponsiveSize(3.4).clamp(13.0, 18.0),
          color: AppColors.textMuted,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: context.getResponsiveSize(3.2).clamp(13.0, 18.0),
          color: AppColors.primaryGold,
          fontWeight: FontWeight.w600,
        ),
        errorStyle: TextStyle(
          fontSize: context.getResponsiveSize(3.0).clamp(12.0, 16.0),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
      ),
    );
  }
}
