import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ratnesh_gold_app/app/routes/app_routes.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;

  final _passwordFocus = FocusNode();
  final _confirmationFocus = FocusNode();

  late final AuthController _authController = Get.isRegistered<AuthController>()
      ? Get.find<AuthController>()
      : Get.put(AuthController());

  bool get _isFormValid =>
      _passwordController.text.isNotEmpty &&
      _confirmationController.text.trim() == "DELETE";

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_refresh);
    _confirmationController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    _passwordFocus.dispose();
    _confirmationFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_isFormValid) return;

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final message = await _authController.deleteAccount(
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (message == null) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Account deleted",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: dialogContext.getResponsiveSize(4.2),
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: dialogContext.getResponsiveSize(3.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "OK",
              style: TextStyle(
                color: AppColors.primaryGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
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
          "Delete Account",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: context.getResponsiveSize(4.5),
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.getResponsiveSize(4)),
          child: Container(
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.delete_forever_rounded,
                        color: AppColors.danger,
                        size: context.getResponsiveSize(5),
                      ),
                    ),
                    SizedBox(width: context.getResponsiveSize(3)),
                    Expanded(
                      child: Text(
                        "This permanently removes your account. You cannot undo this.",
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: context.getResponsiveSize(3.4),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.heightPercent(2)),
                _bullet(
                  context,
                  "Your name, phone number, email, address and GST number are erased.",
                ),
                _bullet(
                  context,
                  "Your password and every active login on every device are removed.",
                ),
                _bullet(
                  context,
                  "Past order records are kept without your personal details, as required by law.",
                ),
                _bullet(
                  context,
                  "Orders still in progress must be delivered or cancelled first.",
                ),
                SizedBox(height: context.heightPercent(2.5)),
                _passwordField(context),
                SizedBox(height: context.heightPercent(1.5)),
                TextField(
                  controller: _confirmationController,
                  focusNode: _confirmationFocus,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(3.5).clamp(14.0, 28.0),
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    labelText: "Type DELETE to confirm",
                    filled: true,
                    fillColor: AppColors.inputFill,
                    labelStyle: TextStyle(
                      fontSize: context
                          .getResponsiveSize(3.4)
                          .clamp(13.0, 18.0),
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                    floatingLabelStyle: TextStyle(
                      fontSize: context
                          .getResponsiveSize(3.2)
                          .clamp(13.0, 18.0),
                      color: AppColors.primaryGold,
                      fontWeight: FontWeight.w600,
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
                ),
                SizedBox(height: context.heightPercent(3)),
                SizedBox(
                  width: double.infinity,
                  height: context.getResponsiveSize(12),
                  child: ElevatedButton(
                    onPressed: (_submitting || !_isFormValid) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      disabledBackgroundColor: AppColors.danger.withValues(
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
                            "Delete my account",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: context.getResponsiveSize(3.5),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bullet(BuildContext context, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(0.8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: context.heightPercent(0.5)),
            child: Icon(
              Icons.circle,
              size: context.getResponsiveSize(1.2),
              color: AppColors.textMuted,
            ),
          ),
          SizedBox(width: context.getResponsiveSize(2)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: context.getResponsiveSize(3.3),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordField(BuildContext context) {
    return TextField(
      controller: _passwordController,
      focusNode: _passwordFocus,
      obscureText: _obscurePassword,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.password],
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => _confirmationFocus.requestFocus(),
      style: TextStyle(
        fontSize: context.getResponsiveSize(3.5).clamp(14.0, 28.0),
        color: AppColors.textDark,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: "Current password",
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: AppColors.textMuted,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
    );
  }
}
