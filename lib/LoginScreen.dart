// Nama file mengikuti nama yang diminta untuk layar ini.
// ignore_for_file: file_names

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

const loginAccent = Color(0xFF80E600);
const _ink = Color(0xFF161814);
const _muted = Color(0xFF545A53);
const _glass = Color(0x80FFFFFF);
const _outline = Color(0xCCFFFFFF);
const _selectedFill = Color(0x3380E600);
const _green = Color(0xFF34531C);
const _glassShadow = BoxShadow(
  color: Color(0x151B2D19),
  blurRadius: 16,
  offset: Offset(0, 8),
);

enum DemoRole {
  toko(
    'Demo Toko',
    'Request dan monitoring produk',
    'store',
    'toko@stoq.example',
  ),
  sales(
    'Demo Sales',
    'Distribusi dan kunjungan',
    'truck',
    'sales@stoq.example',
  ),
  supervisor(
    'Demo Supervisor',
    'Monitoring dan approval AI',
    'shield-check',
    'spv@stoq.example',
  );

  const DemoRole(this.title, this.description, this.iconName, this.email);

  final String title;
  final String description;
  final String iconName;
  final String email;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onLogin, this.onDemoSelected});

  final void Function(String email, String password)? onLogin;
  final ValueChanged<DemoRole>? onDemoSelected;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(text: DemoRole.supervisor.email);
  final _password = TextEditingController();
  DemoRole _selectedRole = DemoRole.supervisor;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final onLogin = widget.onLogin;
    if (onLogin != null) {
      onLogin(_email.text.trim(), _password.text);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Autentikasi belum terhubung.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEAF5DF), Color(0xFFF1F8EF), Color(0xFFE0F4E8)],
            ),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.4,
                colors: [
                  Color(0xFFA4F74A),
                  Color(0x50AEEB76),
                  Color(0x00AEF077),
                ],
                stops: [0, 0.48, 1],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  28,
                  math.max(0.0, 64 - MediaQuery.paddingOf(context).top),
                  28,
                  34,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 346),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Brand(),
                        const SizedBox(height: 22),
                        AutofillGroup(
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _fieldLabel('Email'),
                                _FieldSurface(
                                  child: TextFormField(
                                    controller: _email,
                                    decoration: _fieldDecoration('Email'),
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.username,
                                    ],
                                    validator: (value) =>
                                        value == null ||
                                            !RegExp(
                                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                            ).hasMatch(value.trim())
                                        ? 'Masukkan alamat email yang valid.'
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _fieldLabel('Password'),
                                _FieldSurface(
                                  child: TextFormField(
                                    controller: _password,
                                    obscureText: _hidePassword,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    validator: (value) =>
                                        value == null || value.isEmpty
                                        ? 'Masukkan password.'
                                        : null,
                                    decoration:
                                        _fieldDecoration(
                                          'Masukkan password',
                                        ).copyWith(
                                          suffixIcon: Padding(
                                            padding:
                                                const EdgeInsetsDirectional.only(
                                                  end: 8,
                                                ),
                                            child: IconButton(
                                              tooltip: _hidePassword
                                                  ? 'Lihat password'
                                                  : 'Sembunyikan password',
                                              onPressed: () => setState(() {
                                                _hidePassword = !_hidePassword;
                                              }),
                                              icon: SvgPicture.asset(
                                                _hidePassword
                                                    ? 'assets/icons/eye.svg'
                                                    : 'assets/icons/eye-off.svg',
                                                width: 22,
                                                height: 22,
                                                colorFilter:
                                                    const ColorFilter.mode(
                                                      _ink,
                                                      BlendMode.srcIn,
                                                    ),
                                                excludeFromSemantics: true,
                                              ),
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                FilledButton(
                                  onPressed: _submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: loginAccent,
                                    foregroundColor: _ink,
                                    elevation: 4,
                                    shadowColor: const Color(0x6080E600),
                                    minimumSize: const Size.fromHeight(56),
                                    textStyle: const TextStyle(
                                      fontSize: 17,
                                      fontFamily: 'Montserrat',
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: const Text('Masuk'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Row(
                          children: [
                            Expanded(child: Divider(color: _outline)),
                            Flexible(
                              flex: 4,
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 15),
                                child: Text(
                                  'Atau coba akun demo',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: _muted, fontSize: 14),
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: _outline)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        for (final role in DemoRole.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _DemoCard(
                              role: role,
                              selected: role == _selectedRole,
                              onTap: () {
                                setState(() {
                                  if (_selectedRole != role ||
                                      _email.text != role.email) {
                                    _email.text = role.email;
                                    _password.clear();
                                    _hidePassword = true;
                                  }
                                  _selectedRole = role;
                                });
                                widget.onDemoSelected?.call(role);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _fieldLabel(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
    ),
  );
}

InputDecoration _fieldDecoration(String hint) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(32),
    borderSide: const BorderSide(color: _outline),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted),
    filled: true,
    fillColor: _glass,
    constraints: const BoxConstraints(minHeight: 56),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: loginAccent, width: 2),
    ),
  );
}

class _FieldSurface extends StatelessWidget {
  const _FieldSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 56,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0x18FFFFFF),
              borderRadius: BorderRadius.all(Radius.circular(32)),
              boxShadow: [_glassShadow],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _ink,
            boxShadow: const [
              BoxShadow(
                color: Color(0x5582D62B),
                blurRadius: 48,
                spreadRadius: 12,
              ),
              _glassShadow,
            ],
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Text(
            'S',
            style: TextStyle(
              color: loginAccent,
              fontSize: 36,
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Stoq',
          style: TextStyle(
            color: _ink,
            fontSize: 38,
            height: 46 / 38,
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Intelligent Distribution System',
          textAlign: TextAlign.center,
          style: TextStyle(color: _green, fontSize: 16),
        ),
      ],
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final DemoRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: selected ? loginAccent : _outline,
        width: selected ? 1.5 : 1,
      ),
    );

    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? _selectedFill : _glass,
        elevation: 4,
        shadowColor: const Color(0x301B2D19),
        surfaceTintColor: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xCCFFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/${role.iconName}.svg',
                      width: 24,
                      height: 24,
                      colorFilter: const ColorFilter.mode(
                        _ink,
                        BlendMode.srcIn,
                      ),
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        role.description,
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check : Icons.chevron_right,
                  color: selected ? _green : _muted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
