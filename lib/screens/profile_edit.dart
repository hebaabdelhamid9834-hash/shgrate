import 'dart:convert';
import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/file_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class ProfileEdit extends StatefulWidget {
  const ProfileEdit({super.key});

  @override
  _ProfileEditState createState() => _ProfileEditState();
}

class _ProfileEditState extends State<ProfileEdit> with SafeSetStateMixin<ProfileEdit>{
  final ScrollController _mainScrollController = ScrollController();

  final TextEditingController _nameController =
      TextEditingController(text: user_name.$ ?? "");
  final TextEditingController _phoneController =
      TextEditingController(text: user_phone.$);
  final TextEditingController _emailController =
      TextEditingController(text: user_email.$);
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController =
      TextEditingController();

  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isUploadingImage = false;
  bool _isUpdatingProfile = false;
  bool _isUpdatingPassword = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _mainScrollController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> chooseAndUploadImage(BuildContext context) async {
    if (_isUploadingImage) return;
    HapticFeedback.selectionClick();

    // Android: show disclosure dialog (Google policy)
    if (Platform.isAndroid) {
      final bool? userAgreed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            AppLocalizations.of(context).photo_permission_ucf,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          content: Text(
            AppLocalizations.of(context).this_app_needs_permission,
            style: const TextStyle(fontSize: 13.5, color: MyTheme.font_grey),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                AppLocalizations.of(context).deny_ucf,
                style: const TextStyle(color: MyTheme.font_grey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                AppLocalizations.of(context).continue_ucf,
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );

      if (userAgreed != true || !mounted) return;
    }

    // iOS: directly open picker (Apple rule)
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);

    if (!mounted) return;

    if (pickedFile == null) {
      ToastComponent.showDialog(
        AppLocalizations.of(this.context).no_file_is_chosen,
      );
      return;
    }

    setState(() {
      _isUploadingImage = true;
    });

    try {
      final String base64Image =
          FileHelper.getBase64FormateFile(pickedFile.path);
      final String fileName = pickedFile.path.split("/").last;

      final response = await ProfileRepository()
          .getProfileImageUpdateResponse(base64Image, fileName);

      if (!mounted) return;

      ToastComponent.showDialog(response.message ?? "");

      if (response.result == true) {
        avatar_original.$ = response.path;
        await avatar_original.save();
        if (mounted) {
          setState(() {});
        }
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر تحديث الصورة الشخصية، يرجى المحاولة مرة أخرى'
            : 'Unable to update profile image, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }

  Future<void> _onPageRefresh() async {
    try {
      await AuthHelper().fetch_and_set();
      if (!mounted) return;
      _nameController.text = user_name.$ ?? "";
      _phoneController.text = user_phone.$;
      _emailController.text = user_email.$;
      setState(() {});
    } catch (_) {
      if (!mounted) return;
    }
  }

  Future<void> onPressUpdate() async {
    if (_isUpdatingProfile) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    final String name = _nameController.text.trim();
    final String phone = _phoneController.text.trim();

    if (name.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_your_name);
      return;
    }
    if (phone.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).enter_phone_number,
      );
      return;
    }

    setState(() {
      _isUpdatingProfile = true;
    });

    final String postBody = jsonEncode({"name": name, "phone": phone});
    BuildContext? loadingDialogContext;
    showLoadingDialog(context, (ctx) => loadingDialogContext = ctx);

    try {
      final profileUpdateResponse =
          await ProfileRepository().getProfileUpdateResponse(
        post_body: postBody,
      );

      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
        loadingDialogContext = null;
      }

      if (!mounted) return;

      if (profileUpdateResponse.result == false) {
        ToastComponent.showDialog(profileUpdateResponse.message ?? "");
      } else {
        user_name.$ = name;
        await user_name.save();
        user_phone.$ = phone;
        await user_phone.save();
        if (!mounted) return;
        setState(() {});
        _showSuccessDialog(profileUpdateResponse.message ?? "");
      }
    } catch (_) {
      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
      }
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حفظ التغييرات، يرجى المحاولة مرة أخرى'
            : 'Unable to save changes, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingProfile = false;
        });
      }
    }
  }

  Future<void> onPressUpdatePassword() async {
    if (_isUpdatingPassword) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    final String password = _passwordController.text;
    final String passwordConfirm = _passwordConfirmController.text;

    if (password.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_password);
      return;
    }
    if (password.length < 6) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).password_must_contain_at_least_6_characters,
      );
      return;
    }
    if (passwordConfirm.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).confirm_your_password,
      );
      return;
    }
    if (password != passwordConfirm) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).passwords_do_not_match,
      );
      return;
    }

    setState(() {
      _isUpdatingPassword = true;
    });

    final String postBody = jsonEncode({"password": password});
    BuildContext? loadingDialogContext;
    showLoadingDialog(context, (ctx) => loadingDialogContext = ctx);

    try {
      final profileUpdateResponse =
          await ProfileRepository().getProfileUpdateResponse(
        post_body: postBody,
      );

      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
        loadingDialogContext = null;
      }

      if (!mounted) return;

      if (profileUpdateResponse.result == false) {
        ToastComponent.showDialog(profileUpdateResponse.message ?? "");
      } else {
        _passwordController.clear();
        _passwordConfirmController.clear();
        setState(() {});
        _showSuccessDialog(profileUpdateResponse.message ?? "");
      }
    } catch (_) {
      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
      }
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر تحديث كلمة المرور، يرجى المحاولة مرة أخرى'
            : 'Unable to update password, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingPassword = false;
        });
      }
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          content: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: MyTheme.green.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_rounded,
                  color: MyTheme.green,
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                LangText(context).local.ok,
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void showLoadingDialog(
    BuildContext context,
    ValueChanged<BuildContext> onContextReady,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        onContextReady(dialogContext);
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).please_wait_ucf,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        resizeToAvoidBottomInset: true,
        appBar: buildAppBar(context),
        body: buildBody(context),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      elevation: 0.0,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Text(
        AppLocalizations.of(context).edit_profile_ucf,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildBody(BuildContext context) {
    if (is_logged_in.$ == false) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MyTheme.light_grey),
              ),
              child: Text(
                AppLocalizations.of(context).please_log_in_to_see_the_profile,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        onRefresh: _onPageRefresh,
        displacement: 16,
        child: CustomScrollView(
          controller: _mainScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  buildTopSection(),
                  const SizedBox(height: 16),
                  buildBasicInfo(context),
                  const SizedBox(height: 16),
                  buildChangePassword(context),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTopSection() {
    final String rawAvatarUrl = (avatar_original.$ ?? "").trim();
    final bool hasCustomAvatar = rawAvatarUrl.isNotEmpty &&
        !rawAvatarUrl.contains('assets/img/placeholder');
    final bool isRtl = app_language_rtl.$ ?? true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.mainColor,
                  border: Border.all(color: MyTheme.light_grey, width: 2),
                ),
                child: ClipOval(
                  child: !hasCustomAvatar
                      ? Image.asset(
                          'assets/profile_placeholder.png',
                          fit: BoxFit.cover,
                        )
                      : FadeInImage.assetNetwork(
                          placeholder: 'assets/profile_placeholder.png',
                          image: rawAvatarUrl,
                          fit: BoxFit.cover,
                          imageErrorBuilder: (_, __, ___) => Image.asset(
                            'assets/profile_placeholder.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              if (_isUploadingImage)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.45),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                end: -6,
                bottom: -6,
                child: Semantics(
                  button: true,
                  label: isRtl ? 'تغيير الصورة الشخصية' : 'Change profile photo',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isUploadingImage
                          ? null
                          : () => chooseAndUploadImage(context),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: MyTheme.accent_color,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _isUploadingImage ? null : () => chooseAndUploadImage(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                isRtl ? 'تغيير الصورة الشخصية' : 'Change profile photo',
                style: const TextStyle(
                  fontSize: 13,
                  color: MyTheme.accent_color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBasicInfo(BuildContext context) {
    final String emailText = _emailController.text.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            icon: Icons.person_outline_rounded,
            title: AppLocalizations.of(context).basic_information_ucf,
          ),
          const SizedBox(height: 16),
          _buildFieldLabel(AppLocalizations.of(context).name_ucf),
          const SizedBox(height: 6),
          _buildTextField(
            controller: _nameController,
            hintText: AppLocalizations.of(context).enter_your_name,
            prefixIcon: Icons.badge_outlined,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          _buildFieldLabel(AppLocalizations.of(context).phone_ucf),
          const SizedBox(height: 6),
          _buildTextField(
            controller: _phoneController,
            hintText: "+965xxxxxxxx",
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 14),
          _buildFieldLabel(AppLocalizations.of(context).email_ucf),
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MyTheme.light_grey),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.mail_outline_rounded,
                  size: 19,
                  color: MyTheme.font_grey,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      emailText.isNotEmpty ? emailText : '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: MyTheme.font_grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: MyTheme.grey_153,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildPrimaryButton(
            label: LangText(context).local.update_profile_ucf,
            isLoading: _isUpdatingProfile,
            onTap: onPressUpdate,
          ),
        ],
      ),
    );
  }

  Widget buildChangePassword(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            icon: Icons.lock_outline_rounded,
            title: LangText(context).local.password_changes_ucf,
          ),
          const SizedBox(height: 16),
          _buildFieldLabel(AppLocalizations.of(context).new_password_ucf),
          const SizedBox(height: 6),
          _buildPasswordField(
            controller: _passwordController,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.next,
            onToggleVisibility: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showPassword = !_showPassword;
              });
            },
          ),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context)
                .password_must_contain_at_least_6_characters,
            style: const TextStyle(
              color: MyTheme.font_grey,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          _buildFieldLabel(AppLocalizations.of(context).retype_password_ucf),
          const SizedBox(height: 6),
          _buildPasswordField(
            controller: _passwordConfirmController,
            obscureText: !_showConfirmPassword,
            textInputAction: TextInputAction.done,
            onToggleVisibility: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showConfirmPassword = !_showConfirmPassword;
              });
            },
          ),
          const SizedBox(height: 18),
          _buildPrimaryButton(
            label: LangText(context).local.change_password_ucf,
            isLoading: _isUpdatingPassword,
            onTap: onPressUpdatePassword,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: MyTheme.accent_color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        color: MyTheme.dark_font_grey,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return TextField(
      controller: controller,
      autofocus: false,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: _inputDecoration(
        hintText: hintText,
        prefixIcon: prefixIcon,
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscureText,
    required TextInputAction textInputAction,
    required VoidCallback onToggleVisibility,
  }) {
    return TextField(
      controller: controller,
      autofocus: false,
      obscureText: obscureText,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: textInputAction,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: _inputDecoration(
        hintText: "• • • • • • • •",
        prefixIcon: Icons.key_outlined,
        suffixIcon: IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: MyTheme.accent_color,
            size: 20,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13, color: MyTheme.grey_153),
      filled: true,
      fillColor: MyTheme.mainColor.withValues(alpha: 0.55),
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      prefixIcon: Icon(prefixIcon, size: 19, color: MyTheme.font_grey),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MyTheme.light_grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MyTheme.accent_color, width: 1.4),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return Material(
      color: MyTheme.accent_color,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
