import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../validators/auth_validators.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_scaffold.dart';

/// Pantalla para registrar nuevos usuarios.
///
/// Valida el formulario y delega la creación de la cuenta
/// al AuthBloc. No accede directamente a Firebase.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  /// Clave para validar el formulario completo.
  final _formKey = GlobalKey<FormState>();

  /// Controladores de los campos.
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  /// Controla la visibilidad de las contraseñas.
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  /// Valida los datos y solicita registrar la cuenta.
  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Evita solicitudes duplicadas durante una operación.
    if (context.read<AuthBloc>().state is AuthLoading) {
      return;
    }

    FocusScope.of(context).unfocus();

    // El BLoC ejecutará la operación mediante AuthRepository.
    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        email: _email.text.trim(),
        password: _password.text,
      ),
    );
  }

  /// Regresa a la pantalla de inicio de sesión.
  void _goBack() {
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      // Cierra el formulario cuando el registro tiene éxito.
      listenWhen: (previous, current) =>
          current is AuthAuthenticated && previous is! AuthAuthenticated,
      listener: (context, state) {
        final navigator = Navigator.of(context);

        if (navigator.canPop()) {
          navigator.pop();
        }
      },

      child: AuthScaffold(
        title: 'Crea tu cuenta',
        subtitle: 'Registra un correo y una contraseña para empezar.',

        // Enlace para regresar al formulario de acceso.
        footer: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            const Text('¿Ya tienes cuenta?'),
            TextButton(onPressed: _goBack, child: const Text('Iniciar sesión')),
          ],
        ),

        // Formulario de registro.
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Correo electrónico.
              AuthFormField(
                key: const Key('register_email'),
                controller: _email,
                label: 'Correo electrónico',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: AuthValidators.email,
              ),

              const SizedBox(height: 16),

              // Contraseña.
              AuthFormField(
                key: const Key('register_password'),
                controller: _password,
                label: 'Contraseña',
                icon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: AuthValidators.password,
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

              const SizedBox(height: 16),

              // Confirmación de contraseña.
              AuthFormField(
                key: const Key('register_confirm'),
                controller: _confirmation,
                label: 'Confirma la contraseña',
                icon: Icons.lock_reset_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) =>
                    AuthValidators.confirmPassword(value, _password.text),
                onFieldSubmitted: (_) => _submit(),
              ),

              const SizedBox(height: 24),

              // Botón de registro con indicador de carga.
              BlocBuilder<AuthBloc, AuthState>(
                buildWhen: (previous, current) =>
                    (previous is AuthLoading) != (current is AuthLoading),
                builder: (context, state) {
                  final isLoading = state is AuthLoading;

                  return FilledButton(
                    key: const Key('register_submit'),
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
                        : const Text('Crear cuenta'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
