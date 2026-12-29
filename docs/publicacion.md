# Wallet UNSAAC · Preparación para Google Play

## Ficha propuesta

**Nombre** Wallet UNSAAC

**Descripción breve** Registra gastos e ingresos en soles y analiza tu saldo con filtros y gráficas.

**Descripción larga**

Organiza tus movimientos en soles. Asigna una categoría y fecha a cada ingreso o gasto, busca registros y recupera desde la papelera los que hayas eliminado por error.

Consulta el saldo del período, compara egresos y analiza la distribución por categoría. Activa la privacidad antes de mostrar tu pantalla. Si decides copiar el resumen CSV, revisa el contenido antes de pegarlo en otra aplicación.

Consulta el clima de Cusco y una referencia de cambio de dólares a soles. La tasa es informativa. La aplicación registra movimientos manuales y no procesa transferencias bancarias.

**Categoría propuesta** Finanzas por su finalidad de gestión de gastos. Confirmar la clasificación, el formulario de funciones financieras, los requisitos de cuenta y las políticas vigentes con el titular antes de registrar la aplicación. Contacto de soporte y URL pública de privacidad pendientes.

[Icono 512 × 512](play/icono.png) escalado desde el lanzador original. [Gráfico destacado 1024 × 500](play/destacado.png) con el mismo recurso. Revisar derechos de marca y nitidez antes del envío. Capturar exclusivamente un entorno aislado con datos ficticios, por ejemplo un ingreso de 100 y un gasto de 30. Mostrar Billetera, Panel filtrado, papelera y privacidad. Excluir identidad, notificaciones, consola y portapapeles reales.

## Política de privacidad propuesta

Responsable, canal para derechos, fecha de vigencia y plazos de conservación por confirmar. En el modo conectado usamos Firebase Authentication para autenticar y recuperar el acceso y Cloud Firestore para asociar movimientos a una cuenta. Los movimientos incluyen títulos, importes, categorías, fechas y campos de auditoría. La papelera conserva los documentos. Para solicitar supresión definitiva de cuenta y datos debe habilitarse un canal verificable antes del lanzamiento. Ocultar importes solo modifica la presentación.

El dispositivo guarda preferencias de tema y caché de clima. Puede conservar sesión y datos financieros locales. Al copiar CSV el contenido queda disponible en el portapapeles del sistema. Open-Meteo recibe coordenadas fijas de Cusco y Frankfurter recibe el par USD/PEN. Estos servicios pueden recibir IP y metadatos de conexión. La consulta meteorológica no requiere GPS. La consulta opcional de GitHub usa el servicio de identidad de GitHub si se configura. Evitar habilitarla con tokens privados en distribución.

## Seguridad de datos · borrador para contraste

| Datos | Finalidad y destino | Comprobación antes de declarar |
|---|---|---|
| Correo, perfil, identificador y autenticación | Gestión de cuenta en Firebase Auth | Revisar tratamiento del proveedor, retención y vías de eliminación |
| Actividad financiera e información escrita por el usuario | Sincronización en Firestore | Declarar recopilación en modo conectado y examinar campos libres, caché y borrado lógico |
| IP, metadatos y posibles identificadores de SDK | Operación, seguridad y consultas REST por HTTPS | Auditar dependencias transitivas y contratos para decidir transferencia y compartición |
| Resumen CSV | Acción voluntaria de copia local | Comprobar sincronización del portapapeles y advertencia de privacidad |

Revisar tráfico de release con datos sintéticos y las declaraciones de cada SDK antes de responder sobre cifrado, datos obligatorios y terceros. Para clasificación IARC contestar según el contenido real, incluyendo texto libre, acceso en línea y funciones financieras. El organismo asigna la clasificación.

## Recorrido de publicación

El estudiante llegó a la pantalla de pago de USD 25 y decidió detenerse. Cuenta sin crear, pago no realizado, pista interna y publicación efectiva pendientes. El tiempo de registro no se cronometró. No hay plazo observado de revisión.

Con una cuenta autorizada del docente o grupo, acordar titularidad, permisos, firma y custodia antes de crear la ficha. Configurar Play App Signing, confirmar versión y certificado de carga, completar acceso de revisión con cuenta de demostración aislada, privacidad, eliminación, seguridad de datos, anuncios, público y clasificación. Cargar el AAB en prueba interna, comprobar alertas, seleccionar evaluadores y distribuir el enlace autorizado. Registrar fecha y hora de envío, respuesta, correcciones e instalación y comprobar actualización antes de considerar producción. Consultar las condiciones de acceso a producción de la cuenta. La instalación local es una alternativa sujeta a aceptación docente.

Referencias de consulta [recursos de la ficha](https://support.google.com/googleplay/android-developer/answer/9866151) y [seguridad de datos](https://support.google.com/googleplay/android-developer/answer/10787469).

## Complemento técnico del taller

Flutter 3.50.1 y Dart 3.14.0. En 97,455 s se ejecutó
`flutter build appbundle --release --obfuscate --split-debug-info="$PRIVADO/10.0.0+10"`.
El AAB adicional conserva la versión local 10.0.0+10 y los símbolos ARM, ARM64 y x64 en privado. Bundletool 1.18.2 de [Google](https://github.com/google/bundletool/releases/tag/1.18.2) validó la estructura. El manifest indica pe.edu.unsaac.wallet_unsaac, código 10, mínimo 24 y objetivo 36. Jarsigner y apksigner verificaron el paquete y el APK universal extraído de build-apks en modo universal. Sus certificados coincidieron con el del almacén release. La instalación del universal está pendiente.

El entorno de compilación utilizó OpenJDK 25.0.4.1. AAB de 54 490 121 bytes y APK universal de 53 953 095 bytes. El inventario privado sha.log permite cotejar ambos y el archivo APKS. Conservar los símbolos con el identificador de la compilación y no intercambiarlos entre builds.

## Datos que debe completar el responsable

| Elemento de la ficha | Acción de revisión |
|---|---|
| Responsable y soporte | [Nombre del titular autorizado] · [correo de soporte verificado] |
| Privacidad | [URL HTTPS pública y accesible de la política aprobada] |
| Eliminación | [Canal web de solicitud] y mecanismo en la aplicación. Definir verificación de titular, alcance, excepciones y plazo |
| Acceso del equipo de Play | [Instrucciones de revisión con entorno sintético autorizado]. Nunca enviar cuentas reales |
| Calendario | Registrar envío, solicitud de corrección, aprobación y acceso del primer evaluador en UTC al producirse cada hito |
| Coste | El estudiante no abrió la cuenta ni pagó la tarifa. Los tiempos de revisión siguen sin medirse |

El piloto debe usar una configuración aprobada que separe los datos de prueba del historial de los usuarios. Revisar las políticas de [funciones financieras](https://support.google.com/googleplay/android-developer/answer/13849271) y la [eliminación de cuentas](https://support.google.com/googleplay/android-developer/answer/13327111) en el momento de preparar la cuenta. Contrastar el presupuesto personal con los formularios que muestre Play Console. La categoría de la ficha por sí sola no resuelve la declaración financiera.
