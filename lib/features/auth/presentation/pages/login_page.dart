import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../validators/auth_validators.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_scaffold.dart';

/// Pantalla de inicio de sesión de Wallet UNSAAC.
///
/// Valida los datos localmente y solicita la autenticación
/// mediante AuthBloc, sin acceder directamente a Firebase.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.onRegister});

  /// Acción para abrir el formulario de registro.
  ///
  /// Se conectará en el Paso 15.
  final VoidCallback? onRegister;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  /// Identifica el formulario y permite validarlo.
  final _formKey = GlobalKey<FormState>();

  /// Controladores de los campos.
  final _email = TextEditingController();
  final _password = TextEditingController();

  /// Controla la visibilidad de la contraseña.
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Valida el formulario y solicita iniciar sesión.
  void _submit() {
    // Evita enviar un formulario con datos inválidos.
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Impide solicitudes duplicadas mientras hay una operación.
    if (context.read<AuthBloc>().state is AuthLoading) {
      return;
    }

    // Oculta el teclado antes de procesar la solicitud.
    FocusScope.of(context).unfocus();

    // La pantalla comunica una intención.
    // AuthBloc delegará la autenticación al repositorio.
    context.read<AuthBloc>().add(
      AuthLoginRequested(email: _email.text.trim(), password: _password.text),
    );
  }

  /// Reto 1: abre el formulario de recuperación de contraseña.
  ///
  /// El formulario reutiliza AuthBloc para enviar la solicitud,
  /// sin comunicarse directamente con Firebase.
  void _showPasswordResetDialog() {
    final authBloc = context.read<AuthBloc>();

    // No permite iniciar otra solicitud durante una operación.
    if (authBloc.state is AuthLoading) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _PasswordResetDialog(
          initialEmail: _email.text.trim(),

          // El cuadro de diálogo entrega el correo validado.
          // AuthBloc se encarga de procesar la solicitud.
          onSubmit: (email) {
            authBloc.add(AuthPasswordResetRequested(email: email));
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Inicia sesión',
      subtitle: 'Accede a tu billetera para continuar.',

      // Navegación hacia el registro.
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          // Mensaje para usuarios sin cuenta.
          const Text('¿No tienes cuenta?'),

          // Enlace hacia la pantalla de registro.
          TextButton(
            key: const Key('login_register'),
            onPressed: widget.onRegister,
            child: const Text('Crear cuenta'),
          ),
        ],
      ),

      // Formulario de autenticación.
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Campo de correo electrónico.
            AuthFormField(
              key: const Key('login_email'),
              controller: _email,
              label: 'Correo electrónico',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: AuthValidators.email,
            ),

            const SizedBox(height: 16),

            // Campo de contraseña.
            AuthFormField(
              key: const Key('login_password'),
              controller: _password,
              label: 'Contraseña',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: AuthValidators.password,
              onFieldSubmitted: (_) => _submit(),

              // Mostrar u ocultar la contraseña.
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Reto 1: acceso a la recuperación de contraseña.
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('login_forgot_password'),
                onPressed: _showPasswordResetDialog,
                child: const Text('¿Olvidaste tu contraseña?'),
              ),
            ),

            const SizedBox(height: 16),

            // El botón reacciona al estado de AuthBloc.
            BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (previous, current) =>
                  (previous is AuthLoading) != (current is AuthLoading),
              builder: (context, state) {
                final isLoading = state is AuthLoading;

                return FilledButton(
                  key: const Key('login_submit'),

                  // Desactiva el botón durante la autenticación.
                  onPressed: isLoading ? null : _submit,

                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),

                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Entrar'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Reto 1: formulario para solicitar la recuperación de contraseña.
///
/// Se mantiene separado del formulario de inicio de sesión
/// para que cada uno tenga sus propias validaciones.
class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({
    required this.initialEmail,
    required this.onSubmit,
  });

  /// Correo escrito previamente en LoginPage.
  final String initialEmail;

  /// Notifica que el usuario solicitó la recuperación.
  final ValueChanged<String> onSubmit;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();

    // Reutilizamos el correo introducido en el inicio de sesión.
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  /// Valida el correo y solicita la recuperación.
  void _submit() {
    // Evita solicitudes con un correo vacío o inválido.
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final email = _email.text.trim();

    // Cerramos el diálogo para que el mensaje de confirmación
    // de AuthGate sea visible en la pantalla de inicio.
    Navigator.of(context).pop();

    // No accedemos directamente a Firebase.
    widget.onSubmit(email);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Recuperar contraseña'),

      content: Form(
        key: _formKey,
        child: AuthFormField(
          key: const Key('password_reset_email'),
          controller: _email,
          label: 'Correo electrónico',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],

          // Reutilizamos la validación del formulario de acceso.
          validator: AuthValidators.email,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),

      actions: [
        TextButton(
          key: const Key('password_reset_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),

        FilledButton(
          key: const Key('password_reset_submit'),
          onPressed: _submit,
          child: const Text('Enviar enlace'),
        ),
      ],
    );
  }
}
