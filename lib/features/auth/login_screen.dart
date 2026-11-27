import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/local/app_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppStoreScope.of(
        context,
      ).login(identifier: _identifier.text, password: _password.text);
      if (mounted) context.go('/teams');
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Login',
      subtitle: 'Entre com e-mail ou usuário para acessar sua conta.',
      crumb: 'home › auth › login',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _identifier,
            keyboardType: TextInputType.text,
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(
              labelText: 'E-mail ou usuário',
              hintText: 'voce@exemplo.com',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: const InputDecoration(labelText: 'Senha'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(0xFFF87171))),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Entrando...' : 'Entrar'),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Não tem conta? ',
                style: TextStyle(color: TaticsColors.mist),
              ),
              TextButton(
                onPressed: () => context.go('/register'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Criar conta',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || !_email.text.contains('@')) {
      setState(() => _error = 'Informe nome e um e-mail válido.');
      return;
    }
    if (!RegExp(
      r'^[a-z0-9_]{3,20}$',
    ).hasMatch(_username.text.trim().toLowerCase())) {
      setState(
        () => _error =
            'O nome de usuário usa letras, números e _, com 3 a 20 caracteres.',
      );
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'A senha precisa ter pelo menos 6 caracteres.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      final emailSent = await AppStoreScope.of(context).register(
        name: _name.text,
        username: _username.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text(
            emailSent
                ? 'Conta criada! Enviamos um e-mail de confirmação para $email. Confira também a caixa de spam.'
                : 'Conta criada! Não foi possível enviar o e-mail de confirmação agora.',
          ),
        ),
      );
      context.go('/teams');
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Criar conta',
      subtitle: 'Preencha os dados para montar os playbooks do seu time.',
      crumb: 'home › auth › register',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: 'Nome'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _username,
            autofillHints: const [AutofillHints.newUsername],
            decoration: const InputDecoration(
              labelText: 'Nome de usuário',
              helperText: 'Letras, números e _. De 3 a 20 caracteres.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'E-mail'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: const InputDecoration(labelText: 'Senha'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(0xFFF87171))),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Criando...' : 'Cadastrar'),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Já tem conta? ',
                style: TextStyle(color: TaticsColors.mist),
              ),
              TextButton(
                onPressed: () => context.go('/login'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Entrar',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.crumb,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String crumb;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TaticsColors.night,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final compact = constraints.maxWidth < 600;
            final card = Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: EdgeInsets.all(compact ? 14 : 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: TaticsColors.panel,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: TaticsColors.line),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 18 : 28,
                        compact ? 20 : 28,
                        compact ? 18 : 28,
                        compact ? 18 : 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: compact ? 26 : 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: TaticsColors.mist,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: compact ? 16 : 22),
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );

            if (!wide) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: _AuthCompactBar(),
                    ),
                    card,
                  ],
                ),
              );
            }

            final main = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Text(
                    crumb,
                    style: const TextStyle(
                      color: TaticsColors.mist,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 48).clamp(0, 2000),
                      ),
                      child: card,
                    ),
                  ),
                ),
              ],
            );

            return Row(
              children: [
                const SizedBox(width: 220, child: _AuthSideNav()),
                Expanded(child: main),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AuthCompactBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final onLogin = path == '/login';
    final onRegister = path == '/register';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logo.png',
                width: 26,
                height: 26,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Primeira Descida',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
            ChoiceChip(
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              label: const Text('Login', style: TextStyle(fontSize: 12)),
              selected: onLogin,
              onSelected: (_) => context.go('/login'),
            ),
            const SizedBox(width: 6),
            ChoiceChip(
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              label: const Text('Criar conta', style: TextStyle(fontSize: 12)),
              selected: onRegister,
              onSelected: (_) => context.go('/register'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthSideNav extends StatelessWidget {
  const _AuthSideNav();

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final onLogin = path == '/login';
    final onRegister = path == '/register';

    final brand = DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Primeira Descida',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );

    final links = DecoratedBox(
      decoration: BoxDecoration(
        color: TaticsColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TaticsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AuthLink(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: false,
              onTap: () => context.go('/login'),
            ),
            _AuthLink(
              icon: Icons.login,
              label: 'Login',
              selected: onLogin,
              onTap: () => context.go('/login'),
            ),
            _AuthLink(
              icon: Icons.person_add_alt_1_outlined,
              label: 'Criar conta',
              selected: onRegister,
              onTap: () => context.go('/register'),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          brand,
          const Spacer(),
          links,
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: TaticsColors.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TaticsColors.line),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.help_outline, color: TaticsColors.gold, size: 20),
                  SizedBox(width: 10),
                  Text('Conta', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthLink extends StatelessWidget {
  const _AuthLink({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? TaticsColors.panelLift : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? TaticsColors.cream : TaticsColors.mist,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: selected ? TaticsColors.cream : TaticsColors.mist,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
