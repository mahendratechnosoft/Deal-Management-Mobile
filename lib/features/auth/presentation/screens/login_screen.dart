import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:xpertbiz/core/constants/app_string.dart';
import 'package:xpertbiz/core/images/app_images.dart';
import 'package:xpertbiz/core/utils/app_colors.dart';
import 'package:xpertbiz/core/utils/responsive.dart';
import 'package:xpertbiz/core/utils/validators.dart';
import 'package:xpertbiz/core/widgtes/app_button.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/app_text_field.dart';
import '../../bloc/auth_bloc.dart';
import '../../bloc/auth_event.dart';
import '../../bloc/auth_state.dart';
import '../../data/locale_data/hive_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  void _loadSavedCredentials() {
    final remember = AuthLocalStorage.getRememberMe();
    final email = AuthLocalStorage.getSavedEmail();
    final password = AuthLocalStorage.getSavedPassword();

    if (remember && email != null && email.isNotEmpty) {
      _emailController.text = email;
      if (password != null && password.isNotEmpty) {
        _passwordController.text = password;
      }
      _rememberMe = true;
    } else if (email != null && email.isNotEmpty) {
      // In case remember me was true when saved
      _emailController.text = email;
      if (password != null && password.isNotEmpty) {
        _passwordController.text = password;
      }
      _rememberMe = true;
    } else {
      _rememberMe = remember;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLogin(BuildContext context, AuthState state) {
    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
            LoginEvent(
              _emailController.text.trim(),
              _passwordController.text.trim(),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthSuccess) {
              // Persist or clear credentials on successful login
              AuthLocalStorage.saveCredentials(
                email: _emailController.text.trim(),
                password: _passwordController.text.trim(),
                rememberMe: _rememberMe,
              );

              AppSnackBar.show(
                context,
                message: AppStrings.success,
                type: SnackBarType.success,
              );
              final initialRoute =
                  AuthLocalStorage.getInitialRoute(state.loginResponse);
              context.go(initialRoute);
            } else if (state is AuthFailure) {
              AppSnackBar.show(
                context,
                message: state.message,
                type: SnackBarType.error,
              );
            }
          },
          builder: (context, state) {
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: Responsive.w(20)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Card(
                      color: AppColors.surface,
                      elevation: 10,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Responsive.r(16)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(Responsive.w(20)),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                AppImages.crm,
                                height: Responsive.h(50),
                              ),
                              SizedBox(height: Responsive.h(16)),

                              /// Email
                              AppTextField(
                                hint: AppStrings.email,
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                validator: Validators.email,
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                              SizedBox(height: Responsive.h(16)),

                              /// Password
                              AppTextField(
                                hint: AppStrings.password,
                                controller: _passwordController,
                                validator: Validators.password,
                                obscureText: true,
                                prefixIcon: const Icon(Icons.lock_outline),
                              ),
                              SizedBox(height: Responsive.h(10)),

                              /// Remember Me & Forgot Password Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _rememberMe = !_rememberMe;
                                      });
                                    },
                                    behavior: HitTestBehavior.opaque,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: Checkbox(
                                            value: _rememberMe,
                                            activeColor: const Color(0xFF2563EB),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            side: const BorderSide(
                                              color: Color(0xFF94A3B8),
                                              width: 1.5,
                                            ),
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                            onChanged: (val) {
                                              setState(() {
                                                _rememberMe = val ?? true;
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Remember me',
                                          style: TextStyle(
                                            fontSize: Responsive.sp(12),
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {},
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: Text(
                                      AppStrings.forgotPass,
                                      style: TextStyle(
                                        fontSize: Responsive.sp(12),
                                        color: const Color(0xFF2563EB),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: Responsive.h(16)),

                              /// Login Button
                              Button(
                                text: AppStrings.login,
                                isLoading: state is AuthLoading,
                                onPressed: state is AuthLoading
                                    ? null
                                    : () => _onLogin(context, state),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: Responsive.h(24)),

                    /// Footer
                    Text(
                      AppStrings.copyright,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: Responsive.sp(12),
                        color: AppColors.textLight,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
