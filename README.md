
# Wallet UNSAAC — Sesiones 01 a 10

Aplicación de finanzas personales desarrollada para el curso **Desarrollo de Software II (IF616BIN)** de la Escuela Profesional de Ingeniería Informática y de Sistemas de la Universidad Nacional de San Antonio Abad del Cusco (UNSAAC).

El proyecto integra temas y privacidad de importes, gestión financiera con BLoC,
autenticación con Firebase Authentication, navegación protegida con GoRouter y
persistencia de movimientos con Cloud Firestore.

Las sesiones 05 a 09 incorporan consultas mensuales, papelera, sincronización,
servicios REST, Panel financiero, pruebas, perfilado y revisión de seguridad. El modo local conserva el repositorio en memoria para pruebas.

**Autor:** Timoteo Quispe Merma
**Código universitario:** 224874
**Rama E4:** `sesion-10-cierre` · **Base del taller:** `sesion-10`


## 1. Estado del proyecto

| Verificación | Resultado |
|---|---|
| Flutter | 3.50.1 |
| Dart | 3.14.0 |
| Gradle | 9.5.0 |
| Android Gradle Plugin | 9.3.1 |
| Kotlin Gradle Plugin | 2.4.20 |
| `flutter analyze` | Sin observaciones |
| `flutter test --no-pub` | 348 aprobadas, 0 fallidas · cobertura 87,92 % |
| Reglas con Firebase Emulator Suite | 23 aprobadas, 0 fallidas en demo |
| Compilación Android | Ver resultado del cierre al final |
| Plataforma verificada | Android, emulador Pixel 4 |

La aplicación usa Firestore cuando Firebase está configurado y conserva un modo
local en memoria para ejecutar las funcionalidades de demostración sin conexión.

## 2. Funcionalidades implementadas

### Gestión financiera

- Consulta del saldo disponible.
- Cálculo automático de ingresos y egresos.
- Visualización del historial de movimientos.
- Registro de ingresos de demostración.
- Registro de egresos de demostración.
- Eliminación individual de movimientos.
- Vaciado del historial con diálogo de confirmación.
- Actualización del resumen mediante `RefreshIndicator`.
- Visualización del estado vacío cuando no existen movimientos.
- Manejo de errores y reintento de carga.

### Personalización y privacidad

- Tema claro, oscuro y automático.
- Personalización del color principal.
- Persistencia de las preferencias de tema.
- Ocultamiento y visualización de importes.
- Conservación de las funcionalidades de la sesión 1.

## 3. Requisitos

Para ejecutar el proyecto se necesita:

- Flutter 3.50.1 y Dart 3.14.0, versiones utilizadas en las verificaciones.
- Android SDK configurado.
- Emulador Android o dispositivo físico.
- Java 17 o una versión compatible con las herramientas de compilación.
- Git.
- Conexión a Internet para descargar las dependencias inicialmente.

El proyecto fue desarrollado y verificado en Arch Linux con Visual Studio Code.

## 4. Instalación y ejecución

Para la entrega Android S10 seguir el [manual técnico](docs/manual_tecnico.md) para preparar el Gradle Wrapper y la [guía DEV/PROD](docs/entornos.md) antes de usar un equipo autorizado. Las instrucciones de versiones anteriores corresponden a su rama original.

Clonar el repositorio:

```bash
git clone https://github.com/Timoteo369/wallet-unsaac.git
cd wallet-unsaac
git switch sesion-10-cierre
```

Instalar las dependencias:

```bash
flutter pub get
```

Verificar el código:

```bash
flutter analyze
```

Ejecutar todas las pruebas:

```bash
flutter test
```

Ejecutar específicamente las pruebas del BLoC:

```bash
flutter test test/movements_bloc_test.dart
```

Ejecutar en Android:

```bash
flutter devices
flutter run --flavor dev --dart-define=APP_ENV=dev
```

Generar un APK de depuración:

```bash
flutter build apk --debug --flavor dev --dart-define=APP_ENV=dev
```

El APK generado se encuentra en:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## 5. Arquitectura del proyecto

Se utiliza una arquitectura por capas con separación entre dominio, datos y presentación.

```text
lib/
├── main.dart
├── app.dart
├── firebase_options.dart
├── core/
│   ├── config/      # inicialización Firebase
│   ├── router/      # GoRouter y protección de rutas
│   ├── theme/       # apariencia y persistencia
│   └── utils/       # formato de importes
└── features/
    ├── auth/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    └── wallet/
        ├── domain/        # Movement, WalletSummary y WalletRepository
        ├── data/          # mapper, repositorios en memoria y Firestore
        └── presentation/  # BLoC, cubits, páginas y widgets
```

### Regla de dependencia

```text
Presentation → Domain ← Data
```

El dominio define las entidades y los contratos del repositorio.

La capa de datos implementa esos contratos y administra los movimientos en
memoria o en Firestore, según el modo de ejecución.

La capa de presentación utiliza BLoC para transformar eventos en estados que la interfaz pueda representar.

La pantalla no accede directamente a un repositorio concreto. `GoRouter`
protege las rutas y los BLoC descartan datos de sesiones anteriores.

## 6. Gestión de estado con BLoC

La sesión 2 introduce `MovementsBloc`, encargado de coordinar las operaciones financieras.

### Eventos

| Evento | Responsabilidad |
|---|---|
| `MovementsStarted` | Cargar los movimientos |
| `MovementAdded` | Registrar un movimiento |
| `MovementRemoved` | Eliminar un movimiento por identificador |
| `MovementsCleared` | Vaciar el historial |

### Estados

| Estado | Significado |
|---|---|
| `MovementsInitial` | Estado inicial |
| `MovementsLoading` | Carga en ejecución |
| `MovementsReady` | Resumen financiero disponible |
| `MovementsFailure` | Error durante una operación |

Los eventos y estados utilizan `Equatable` para permitir la comparación por valor.

### Flujo de funcionamiento

```text
Interacción del usuario
         |
         v
     Evento BLoC
         |
         v
    MovementsBloc
         |
         v
   WalletRepository
         |
         v
  Resultado o excepción
         |
         v
     Nuevo estado
         |
         v
      BlocBuilder
         |
         v
  Interfaz actualizada
```

Las operaciones de registro, eliminación y vaciado actualizan el resumen financiero sin necesidad de consultar nuevamente el repositorio.

## 7. Repositorio de movimientos

La interfaz `WalletRepository` define lectura reactiva y operaciones de
movimientos. Sus métodos principales son:

```dart
Future<WalletSummary> loadSummary();
Stream<WalletSummary> watchSummary();
Stream<WalletSummary> watchMonth(DateTime month);
Future<WalletSummary> addMovement(Movement movement);
Future<WalletSummary> updateMovement(Movement movement);
Future<WalletSummary> softDelete(String movementId);
Future<WalletSummary> removeMovement(String movementId);
Future<WalletSummary> clearMovements();
```

`InMemoryWalletRepository` y `FirestoreWalletRepository` implementan el mismo
contrato. La eliminación conserva los documentos y excluye los movimientos
marcados de los resúmenes.

Cada operación devuelve un nuevo resumen con una lista inmutable.

Los totales financieros se calculan en `WalletSummary`, evitando duplicar los cálculos en la interfaz.

### Datos de demostración

Al iniciar la aplicación con los datos originales se obtiene:

| Concepto | Valor |
|---|---:|
| Ingresos | S/ 1,770.00 |
| Egresos | S/ 495.40 |
| Saldo | S/ 1,274.60 |
| Movimientos | 7 |

En modo local, los movimientos de demostración no se guardan permanentemente;
al reiniciar el proceso se recuperan los datos iniciales. Con Firestore, los
movimientos persisten por UID.

## 8. Pruebas automatizadas

Se utilizan `flutter_test` y `bloc_test` para verificar el comportamiento de los componentes.

La ejecución completa de S5 registró **188 pruebas Flutter aprobadas** y
**5 pruebas locales de reglas** con Firebase Emulator Suite, sin fallos.

### Pruebas específicas de MovementsBloc

| N.º | Escenario |
|---|---|
| 1 | Carga correcta: `Loading → Ready` |
| 2 | Registro correcto de un movimiento |
| 3 | Eliminación correcta por identificador |
| 4 | Vaciado correcto del historial |
| 5 | Error durante la carga |
| 6 | Error durante el registro |
| 7 | Error durante la eliminación |
| 8 | Error durante el vaciado |
| 9 | Recuperación después de un error de carga |

Las pruebas utilizan un repositorio simulado que permite controlar las operaciones y provocar fallos sin depender de Firebase ni de conexiones externas.

### Otras verificaciones

El proyecto también conserva pruebas de:

- Cálculo de saldos, ingresos y egresos.
- Formato de importes y fechas.
- Repositorio en memoria.
- Comparación de entidades y estados.
- `BalanceCubit` de la sesión anterior.
- Interfaz de saldo y movimientos.
- Privacidad de importes.
- Cambio y persistencia de temas.
- Personalización de colores.

## 9. Configuración de Firebase

La aplicación puede ejecutarse sin configurar Firebase.

Mientras `lib/firebase_options.dart` conserve los marcadores de posición, la aplicación utiliza el modo local y muestra el estado correspondiente.

Para conectar un proyecto de Firebase:

1. Crear un proyecto en https://console.firebase.google.com/.
2. Registrar la aplicación Android utilizando el `applicationId` configurado en `android/app/build.gradle.kts`.
3. Instalar FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
```

4. Configurar Firebase:

```bash
flutterfire configure
```

5. Seleccionar el proyecto y la plataforma Android.
6. Verificar los archivos generados antes de publicarlos en un repositorio.

No deben versionarse credenciales privadas, archivos de cuentas de servicio ni claves de firma.

Si `firebase_options.dart` pasa a contener configuración real, revisar su contenido y las políticas de publicación del proyecto antes de realizar un commit.

## 10. Decisiones de diseño

### 10.1. Separación entre interfaz y repositorio

La pantalla envía eventos a `MovementsBloc`, en lugar de invocar directamente los métodos del repositorio.

Esto permite modificar la fuente de datos y realizar pruebas unitarias sin construir la interfaz gráfica.

### 10.2. Entidades y estados con Equatable

`Movement`, `WalletSummary`, los eventos y los estados utilizan comparación por valor.

Esto facilita verificar las transiciones de estado y evita depender de la identidad de los objetos.

### 10.3. Resúmenes financieros calculados en el dominio

`WalletSummary` calcula los ingresos, los egresos y el saldo a partir de los movimientos.

De esta forma, los cálculos se realizan en una única capa y pueden reutilizarse en diferentes interfaces o repositorios.

### 10.4. Conservación de las funcionalidades anteriores

La migración a `MovementsBloc` mantiene `ThemeCubit` y `PrivacyCubit`.

La gestión del tema y de la privacidad permanece separada de las operaciones financieras.

### 10.5. Repositorio en memoria

La implementación local permite desarrollar y probar el flujo financiero sin configurar Firebase.

Su comportamiento se puede sustituir posteriormente por otra implementación del contrato `WalletRepository`.

## 11. Errores frecuentes

| Problema | Causa posible | Solución |
|---|---|---|
| Firebase no configurado | Se utilizan marcadores de posición | Configurar Firebase si se necesita conexión |
| `ProviderNotFoundException` | Falta un provider en las pruebas | Inyectar los providers necesarios |
| Error de versión de Gradle | Gradle incompatible con Flutter | Revisar el wrapper y las versiones de plugins |
| Cierre inesperado del emulador | Memoria RAM insuficiente | Detener Gradle y reducir procesos simultáneos |
| Fallo en pruebas de BLoC | Secuencia de estados inesperada | Comparar los estados esperados y observados |
| Import Material obsoleto | Migración pendiente | Utilizar la migración oficial a `material_ui` |

### Configuración de memoria utilizada

Para el entorno de desarrollo con 8 GB de RAM se configuraron límites de memoria en `android/gradle.properties`, junto con un máximo de dos trabajadores de Gradle.

Estos valores corresponden al entorno de desarrollo utilizado y pueden necesitar ajustes en otros equipos.

## 12. Uso de herramientas de inteligencia artificial

Durante el desarrollo se utilizaron ChatGPT y Codex para comprender BLoC,
revisar errores, implementar la integración de S3 y la navegación de S4, diseñar
y ejecutar pruebas y revisar evidencias suministradas por el autor. El autor
realizó las verificaciones manuales en Android. Los resultados automatizados
y manuales se distinguen en la verificación de S4; no se incluyen prompts ni
conversaciones privadas en el repositorio.

Las soluciones fueron incorporadas al proyecto y contrastadas mediante análisis estático, pruebas automatizadas y ejecución en el emulador Android.

El código y sus decisiones técnicas deben poder explicarse y defenderse durante la evaluación académica.

## 13. Referencias

- Bloc Library. Documentación oficial: https://bloclibrary.dev/
- Flutter. Documentación oficial: https://docs.flutter.dev/
- Flutter. Pruebas: https://docs.flutter.dev/testing
- Firebase. Documentación oficial: https://firebase.google.com/docs
- Dart. Documentación oficial: https://dart.dev/
- Gradle. Manual de usuario: https://docs.gradle.org/current/userguide/userguide.html

## 14. Uso académico

Proyecto desarrollado con fines académicos en la Escuela Profesional de Ingeniería Informática y de Sistemas de la UNSAAC.

El código de la sesión 2 se encuentra en la rama `sesion-02`.


## Reto 1: Edición de movimientos

### Objetivo

Permitir corregir el título y el monto de un movimiento financiero
sin eliminarlo ni registrarlo nuevamente.

### Funcionalidades implementadas

- `Movement.copyWith()` permite crear una versión actualizada del movimiento sin cambiar su ID.
- `MovementUpdated` representa una solicitud de edición.
- `WalletRepository.updateMovement()` amplía el contrato del dominio.
- `InMemoryWalletRepository` reemplaza el movimiento por su ID, conservando su posición.
- `MovementsBloc` procesa el evento y emite un resumen financiero actualizado.
- `MovementTile` incorpora una acción de edición.
- `MovementEditDialog` permite modificar el título y el monto con validaciones.

### Decisiones de diseño

**1. Conservación de la identidad del movimiento**

Se utiliza `copyWith()` sin permitir modificar el identificador.
El repositorio busca el movimiento mediante su ID y lo reemplaza en
la misma posición. Esto evita duplicados y conserva el orden del historial.

**2. Separación entre interfaz y lógica de negocio**

El formulario únicamente valida los datos y devuelve un movimiento
actualizado. La pantalla envía `MovementUpdated` al BLoC, que delega
la operación al repositorio. El saldo se recalcula en `WalletSummary`,
no en la interfaz.

**3. Validación de entradas**

El formulario exige un título no vacío y un monto numérico, finito
y mayor que cero. Si el usuario cancela, no se envía ningún evento
de actualización.

### Pruebas y verificaciones

Se incorporaron pruebas para:

- `Movement.copyWith()`.
- Actualización mediante `MovementsBloc`.
- Actualización del repositorio y manejo de identificadores inexistentes.
- Guardado, cancelación y validaciones del formulario.

Resultados de verificación:

- `flutter test`: 62 pruebas aprobadas.
- `flutter analyze`: sin problemas.
- Compilación Android de depuración: exitosa.
- Verificación manual en el emulador Pixel 4: edición de ingresos,
  edición de egresos y recálculo del saldo correctos.

### Rama de desarrollo

`reto-1`


## Reto 2: Guardado visible con copyWith

### Objetivo

Proporcionar retroalimentación visual durante el registro de un
movimiento financiero, manteniendo visibles el saldo y el historial.

### Funcionalidades implementadas

- Se incorporó `isSaving` a `MovementsReady`, con valor inicial `false`.
- Se implementó `MovementsReady.copyWith()` para actualizar el estado
  sin modificar su instancia original.
- Se añadió `isSaving` a las propiedades de `Equatable`.
- `MovementsBloc` activa el estado de guardado antes de llamar al repositorio.
- Al finalizar correctamente, el BLoC emite el resumen actualizado con
  `isSaving: false`.
- La interfaz muestra una barra de progreso y el mensaje "Guardando..."
  mientras se procesa el registro.
- El saldo y la lista de movimientos permanecen visibles durante el guardado.

### Decisiones de diseño

**1. Estado inmutable**

Se utiliza `copyWith()` para crear nuevas instancias de `MovementsReady`.
El resumen financiero existente se conserva mientras `isSaving` cambia
de `false` a `true`.

**2. Comparación de estados**

Se incluye `isSaving` en `props` para que `Equatable` reconozca los
cambios del indicador. Se evita emitir nuevamente el estado de guardado
cuando `isSaving` ya es `true`.

**3. Manejo de errores**

Si el registro falla, se emite `MovementsFailure`, reutilizando el
mecanismo de errores existente.

Esta decisión simplifica el Reto 2, aunque reemplaza temporalmente
el historial por una vista de error. La conservación del contexto
ante errores se abordará en el Reto 3.

**4. Pruebas deterministas**

Se utiliza `Completer` para controlar cuándo finaliza el guardado
en las pruebas de interfaz, sin depender de tiempos artificiales.

### Pruebas y verificaciones

Se verificaron los siguientes comportamientos:

- `isSaving` tiene `false` como valor predeterminado.
- `copyWith()` conserva la inmutabilidad del estado.
- `Equatable` distingue los cambios de `isSaving`.
- El BLoC emite la secuencia `Ready(true)` y `Ready(false)`.
- El indicador aparece sin ocultar el historial.
- El indicador desaparece al finalizar el registro.
- Un error durante el guardado produce `MovementsFailure`.

Resultados:

- `flutter test`: 69 pruebas aprobadas.
- `flutter analyze`: sin problemas.

### Rama de desarrollo

`reto-2`


## Reto 3: Error visible y reintento

### Objetivo

Mejorar el manejo de errores de Wallet UNSAAC para informar al
usuario sobre operaciones fallidas sin perder el historial
financiero previamente cargado.

### Funcionalidades implementadas

- Se amplió `MovementsFailure` para conservar opcionalmente el
  último `WalletSummary` disponible.
- `MovementsBloc` conserva el resumen anterior cuando falla
  una operación de registro, eliminación, edición o vaciado.
- Las recargas también conservan el resumen previo cuando fallan.
- Se implementó `BlocListener` para escuchar los nuevos errores.
- Se muestra un `SnackBar` con el mensaje correspondiente y una
  acción "Reintentar".
- Los errores de carga inicial mantienen la pantalla de error.
- Los errores de operaciones sobre un historial existente
  conservan el saldo y los movimientos visibles.
- `WalletApp` permite inyectar un `WalletRepository` para pruebas.

### Decisiones de diseño

**1. Conservación del historial**

`MovementsFailure` incorpora un atributo opcional `summary`.
Cuando existe información financiera previa, el BLoC la conserva
para evitar que un error elimine temporalmente el contexto visual.

Cuando no existe un resumen previo, como durante una carga inicial
fallida, se mantiene la pantalla de error.

**2. Separación de responsabilidades**

`BlocBuilder` construye la interfaz según el estado del BLoC,
mientras que `BlocListener` gestiona las notificaciones.

La lógica de acceso a los datos continúa dentro del repositorio
y del BLoC, no en la pantalla.

**3. Control de notificaciones**

Se utiliza `listenWhen` para reaccionar únicamente a estados
`MovementsFailure` nuevos y diferentes del estado anterior.

El `ScaffoldMessenger` elimina notificaciones anteriores antes
de mostrar un nuevo error.

**4. Estrategia de reintento**

La acción "Reintentar" envía `MovementsStarted`, solicitando
una nueva consulta del repositorio.

Se conserva este comportamiento para evitar duplicar operaciones
de escritura cuando se desconoce si llegaron a completarse.

**5. Inyección de dependencias**

`WalletApp` acepta un repositorio opcional. En ejecución normal
utiliza `InMemoryWalletRepository`; en las pruebas recibe
implementaciones simuladas que permiten provocar errores
controlados sin utilizar servicios externos.

### Pruebas y verificaciones

Se verificaron los siguientes comportamientos:

- Conservación del historial ante errores de registro.
- Conservación del historial ante errores de eliminación.
- Conservación del resumen durante una recarga fallida.
- Aparición de un único `SnackBar` ante un fallo simulado.
- Funcionamiento del botón "Reintentar".
- Consulta del repositorio después del reintento.
- Conservación del saldo y ausencia de movimientos duplicados.

Resultados:

- `flutter test`: 73 pruebas aprobadas.
- `flutter analyze`: sin problemas.
- Pruebas de interfaz realizadas con repositorios simulados,
  sin conexión de red.

### Rama de desarrollo

`reto-3`


## Reto 4: Filtrado de movimientos con BlocSelector

### Objetivo

Implementar filtros de visualización para los movimientos financieros
de Wallet UNSAAC, utilizando BLoC y BlocSelector, sin modificar
los cálculos del resumen financiero.

### Funcionalidades implementadas

- Se creó el enum `MovementFilter` con tres opciones:
  `all`, `income` y `expense`.
- Se incorporó `filter` al estado `MovementsReady`.
- Se implementó el getter `visibleMovements` para obtener
  los movimientos correspondientes al filtro seleccionado.
- Se amplió `copyWith()` y `props` para gestionar correctamente
  los cambios de filtro.
- Se creó el evento `MovementsFilterChanged`.
- Se implementó su manejador en `MovementsBloc`.
- Se conserva el filtro seleccionado durante operaciones
  de registro, edición, eliminación y recarga.
- Los errores de operaciones conservan el resumen y filtro
  previamente disponibles.
- Se incorporaron controles visuales para seleccionar
  Todos, Ingresos y Egresos.
- Se utilizó `BlocSelector` para seleccionar la información
  necesaria para construir los controles y la lista filtrada.
- Se implementó un mensaje cuando el filtro seleccionado
  no contiene movimientos.

### Decisiones de diseño

**1. Separación entre datos y presentación**

El filtrado se realiza sobre los movimientos disponibles
en `MovementsReady.visibleMovements`.

El repositorio mantiene el historial financiero completo.
Seleccionar un filtro no elimina registros ni modifica
el resumen financiero.

**2. Conservación de los cálculos financieros**

Los valores de ingresos, egresos y saldo se calculan
utilizando el resumen completo (`WalletSummary`).

Cambiar de filtro modifica solamente los movimientos
mostrados en pantalla.

**3. Uso de BlocSelector**

Se emplea `BlocSelector` para seleccionar únicamente
la información requerida por los controles y la lista.

Esto permite evitar reconstrucciones innecesarias cuando
cambian otras propiedades del estado que no afectan
directamente al filtro o al historial mostrado.

**4. Persistencia del filtro seleccionado**

El filtro se conserva al finalizar operaciones exitosas
y cuando se producen errores.

El cambio de filtro no realiza consultas adicionales
al repositorio ni modifica los datos almacenados.

**5. Compatibilidad con retos anteriores**

Se mantuvieron las funcionalidades existentes:

- Edición y eliminación de movimientos.
- Indicador visible durante el registro.
- Notificaciones de error mediante SnackBar.
- Acción de reintento.
- Privacidad de importes financieros.
- Actualización del saldo y del historial.

### Pruebas implementadas

Se añadieron pruebas para verificar:

- Filtro Todos: muestra todos los movimientos.
- Filtro Ingresos: muestra únicamente ingresos.
- Filtro Egresos: muestra únicamente egresos.
- Conservación del saldo al cambiar de filtro.
- Funcionamiento de `copyWith()` y Equatable.
- Cambio de filtro sin consultar el repositorio.
- Ausencia de emisiones duplicadas al seleccionar
  el mismo filtro.
- Conservación del filtro durante registros exitosos
  y fallidos.
- Conservación del filtro durante recargas exitosas
  y fallidas.
- Funcionamiento de los controles visuales.
- Presentación del mensaje cuando el filtro está vacío.
- Edición de movimientos con filtros activos.
- Eliminación de movimientos con filtros activos.

También se adaptaron tres pruebas de interfaz anteriores
para contemplar la altura adicional de los controles
de filtrado en el ListView.

### Resultados de verificación

- `flutter test`: 87 pruebas aprobadas.
- `flutter analyze`: ningún problema detectado.
- Pruebas realizadas con repositorios simulados,
  sin depender de conexiones de red.

### Rama de desarrollo

`reto-4`


---

## Sesión 03: Autenticación con Firebase y gestión de sesión mediante BLoC

### Objetivo

Implementar un sistema de autenticación que permita registrar usuarios, iniciar y cerrar sesión, recuperar una sesión existente y controlar el acceso a la billetera mediante estados administrados por BLoC.

### Configuración de Firebase Authentication

**Proyecto Firebase:** `wallet-unsaac-fc514`
**Proveedor habilitado:** Email/Password
**Plataforma configurada:** Android
**Application ID:** `pe.edu.unsaac.wallet_unsaac`

Para configurar Firebase en una instalación de desarrollo, es necesario disponer de Firebase CLI y FlutterFire CLI, iniciar sesión con una cuenta autorizada y ejecutar:

```bash
flutterfire configure \
  --project=wallet-unsaac-fc514 \
  --platforms=android \
  --android-package-name=pe.edu.unsaac.wallet_unsaac \
  --out=lib/firebase_options.dart
```

El archivo `firebase_options.dart` contiene la configuración pública del cliente Firebase. No deben incorporarse claves privadas de servicio ni credenciales de usuarios.

El proveedor Email/Password debe estar habilitado en Firebase Console, dentro de Authentication > Sign-in method.

### Arquitectura de autenticación

Se mantiene la separación de responsabilidades entre dominio, datos y presentación.

```text
lib/features/auth/
├── domain/
│   ├── auth_user.dart
│   ├── auth_failure.dart
│   └── auth_repository.dart
├── data/
│   ├── firebase_auth_error_mapper.dart
│   ├── firebase_auth_repository.dart
│   └── in_memory_auth_repository.dart
└── presentation/
    ├── bloc/
    │   ├── auth_bloc.dart
    │   ├── auth_event.dart
    │   └── auth_state.dart
    ├── pages/
    │   ├── auth_gate.dart
    │   ├── login_page.dart
    │   └── register_page.dart
    ├── validators/
    │   └── auth_validators.dart
    └── widgets/
        ├── auth_form_field.dart
        └── auth_scaffold.dart
```

`AuthRepository` establece el contrato de autenticación. `FirebaseAuthRepository` implementa las operaciones reales con Firebase, mientras que `InMemoryAuthRepository` proporciona una implementación de demostración.

`AuthBloc` administra los eventos y estados de autenticación. `AuthGate` decide qué pantalla debe visualizarse según el estado de la sesión.

### Eventos y estados

| Evento | Responsabilidad |
|---|---|
| `AuthStarted` | Observar y recuperar la sesión |
| `AuthLoginRequested` | Solicitar el inicio de sesión |
| `AuthRegisterRequested` | Registrar un usuario |
| `AuthLogoutRequested` | Solicitar el cierre de sesión |

| Estado | Significado |
|---|---|
| `AuthInitial` | Estado inicial |
| `AuthLoading` | Operación en ejecución |
| `AuthAuthenticated` | Usuario autenticado |
| `AuthUnauthenticated` | Usuario sin sesión activa |

### Flujo de autenticación

```text
Inicio de aplicación
        |
        v
FirebaseBootstrap
        |
        v
     AuthBloc
        |
        v
    AuthStarted
        |
        v
authStateChanges()
        |
        v
      AuthGate
        |
        +---- Sesión activa ----> WalletHomePage
        |
        +---- Sin sesión -------> LoginPage
                                     |
                                     v
                                RegisterPage
```

El registro y el inicio de sesión generan estados autenticados cuando las operaciones son exitosas. Al cerrar sesión, `AuthGate` regresa a la pantalla de acceso.

### Persistencia de sesión

Firebase Authentication conserva la sesión del usuario y permite recuperarla al iniciar nuevamente la aplicación.

La persistencia se verificó en Android 15 mediante el emulador Pixel 4, deteniendo la aplicación con `am force-stop` y volviendo a iniciarla. La billetera apareció sin solicitar nuevamente las credenciales.

No se almacenan contraseñas ni tokens de autenticación mediante `SharedPreferences`.

### Modo local

La cuenta de demostración en memoria solo se precarga si se define
WALLET_DEMO_PASSWORD al compilar. Se puede usar
`flutter run --dart-define-from-file=../demo.local.json` con un JSON
privado fuera del repositorio. Usa exclusivamente datos ficticios porque
los valores de compilación quedan incluidos en la aplicación. El repositorio
local también permite registrar cuentas efímeras sin precargar la demo.

Si Firebase está inicializado, la aplicación utiliza `FirebaseAuthRepository`.

Si Firebase no está disponible, se dispone de `InMemoryAuthRepository` para demostraciones y pruebas. Esta implementación mantiene sus datos únicamente en memoria y no constituye autenticación real.

Por compatibilidad con las pruebas de las sesiones anteriores, cuando Firebase no está disponible y no se inyecta un repositorio de autenticación, la aplicación conserva el acceso directo a la billetera de demostración.

Las pruebas de integración pueden activar `AuthGate` inyectando un repositorio falso.

### Manejo de errores de autenticación

Los códigos técnicos de Firebase son traducidos mediante `FirebaseAuthErrorMapper` a motivos y mensajes definidos por la aplicación.

| Código Firebase | Motivo de dominio | Mensaje o tratamiento |
|---|---|---|
| `invalid-email` | `invalidEmail` | Correo con formato inválido |
| `user-not-found` | `invalidCredentials` | Credenciales incorrectas |
| `wrong-password` | `invalidCredentials` | Credenciales incorrectas |
| `invalid-credential` | `invalidCredentials` | Credenciales incorrectas |
| `user-disabled` | `userDisabled` | Cuenta deshabilitada |
| `email-already-in-use` | `emailAlreadyInUse` | Correo ya registrado |
| `weak-password` | `weakPassword` | Contraseña demasiado débil |
| `operation-not-allowed` | `operationNotAllowed` | Proveedor no habilitado |
| `too-many-requests` | `tooManyRequests` | Demasiados intentos |
| `network-request-failed` | `network` | Problema de conexión |
| Cualquier otro código | `unknown` | Error genérico |

Los mensajes definitivos se encuentran centralizados en `AuthMessages`. Los errores de inicio de sesión no deben revelar si un correo electrónico está registrado.

### Pruebas automatizadas

Se emplea `FakeAuthRepository` para evaluar el comportamiento de la autenticación sin conectarse a Firebase.

| Grupo de pruebas incorporado en la Sesión 03 | Cantidad |
|---|---:|
| `AuthBloc` | 9 |
| `AuthValidators` | 9 |
| `FirebaseAuthErrorMapper` | 12 |
| Widget Tests de autenticación | 4 |
| **Total de pruebas nuevas** | **34** |

La suite completa alcanzó **121 pruebas aprobadas en la base S3**, incluyendo las 87 pruebas existentes antes de incorporar los tests de autenticación.

Comandos de verificación:

```bash
flutter analyze
flutter test
```

Pruebas específicas:

```bash
flutter test test/auth_bloc_test.dart
flutter test test/auth_validators_test.dart
flutter test test/auth_error_mapper_test.dart
flutter test test/auth_widget_test.dart
```

### Evidencias de funcionamiento

Se verificó manualmente en Pixel 4 con Android 15:

- Registro exitoso con Firebase Authentication.
- Creación del usuario en Firebase Console.
- Inicio de sesión con una cuenta registrada.
- Acceso a WalletHomePage después de autenticarse.
- Confirmación y cierre de sesión.
- Retorno a LoginPage después de cerrar sesión.
- Recuperación de la sesión después de reiniciar la aplicación.

Los saldos y movimientos financieros permanecen en el repositorio de demostración y no se guardan en Firebase.

### Lista de verificación histórica de D2 parcial (S3)

- [x] Proveedor Email/Password habilitado.
- [x] Dependencias Firebase incorporadas.
- [x] AuthUser, AuthRepository y AuthBloc implementados.
- [x] Errores técnicos traducidos a mensajes de dominio.
- [x] Recuperación de sesión mediante authStateChanges.
- [x] AuthGate integrado con LoginPage y WalletHomePage.
- [x] Registro e inicio de sesión validados.
- [x] Cierre de sesión con confirmación.
- [x] Pruebas del BLoC y de interfaz aprobadas.
- [x] Flutter analyze sin observaciones.
- [x] Documentación de la Sesión 03 incorporada.
- [ ] Verificación final de archivos sensibles antes del commit.

### Continuidad con S4

Los tres retos de S3 están integrados: recuperación de contraseña, edición del
nombre y avisos de interrupción de sesión. S4 incorpora GoRouter y rutas
protegidas. La lista vigente de verificación se encuentra al final de este README.

## Reto 1 de la Sesión 03: Recuperación de contraseña

**Rama:** `sesion-03-reto-1`

### Objetivo

Permitir que los usuarios soliciten un correo de recuperación de
contraseña mediante Firebase Authentication, manteniendo la separación
entre presentación, lógica de negocio y acceso a datos.

### Implementación

- **AuthRepository:** incorpora `sendPasswordResetEmail`.
- **FirebaseAuthRepository:** solicita el correo a Firebase Authentication.
- **InMemoryAuthRepository:** simula la operación sin enviar correos.
- **AuthBloc:** gestiona el evento `AuthPasswordResetRequested`.
- **LoginPage:** incorpora el enlace «¿Olvidaste tu contraseña?».
- **Formulario:** valida el correo mediante `AuthValidators.email`.
- **AuthGate:** muestra el mensaje de confirmación.

### Seguridad

La aplicación utiliza un mensaje genérico de confirmación para no
revelar si un correo electrónico pertenece a una cuenta registrada.

No se almacenan manualmente contraseñas ni códigos de recuperación.

### Pruebas automatizadas

Se incorporaron seis pruebas:

1. Solicitud de recuperación exitosa.
2. Manejo de errores de conexión.
3. Protección frente a enumeración de cuentas.
4. Apertura del formulario de recuperación.
5. Validación de correos vacíos e inválidos.
6. Envío de un correo válido y visualización de la confirmación.

**Resultado:** 127 pruebas aprobadas en la suite completa,
sin observaciones de análisis estático.

### Validación manual con Firebase

La aplicación se compiló e instaló en un emulador Android.
Se verificó lo siguiente:

- Visualización del enlace de recuperación en LoginPage.
- Apertura del formulario correspondiente.
- Solicitud de recuperación con una cuenta de prueba.
- Visualización del mensaje genérico de confirmación.
- Recepción del correo de recuperación enviado por Firebase.

La recepción del correo fue satisfactoria. No se realizó una
verificación del cambio efectivo de contraseña.

### Evidencias

Se conservaron capturas de la pantalla de inicio de sesión,
el formulario de recuperación, el mensaje de confirmación
y el correo recibido. Los datos personales y enlaces de
recuperación deben ocultarse antes de incorporarlos al informe.

## Reto 2 de la Sesión 03: Edición del nombre para mostrar

**Rama:** `sesion-03-reto-2`

### Objetivo

Permitir que un usuario autenticado modifique su nombre visible
desde Wallet UNSAAC, manteniendo su identificador único (UID),
correo electrónico y sesión de autenticación.

### Implementación

- **AuthRepository:** incorpora `updateDisplayName(String name)`.
- **FirebaseAuthRepository:** actualiza el perfil del usuario
  mediante Firebase Authentication y recupera sus datos.
- **InMemoryAuthRepository:** simula la actualización y conserva
  los cambios durante la vida del repositorio.
- **AuthUser:** utiliza los atributos `uid`, `email` y `displayName`,
  junto con los getters `initial` y `label`.
- **AuthBloc:** gestiona `AuthDisplayNameUpdateRequested` y emite
  un nuevo estado `AuthAuthenticated` con el perfil actualizado.
- **EditDisplayNameDialog:** permite editar el nombre desde un
  formulario independiente, con validación de campos vacíos.
- **WalletHomePage:** incorpora la opción «Editar perfil»,
  el saludo personalizado y la inicial del usuario en el avatar.

### Validaciones y seguridad

- No se admiten nombres vacíos o compuestos solo por espacios.
- Los nombres se normalizan eliminando espacios externos.
- La edición no modifica el UID ni el correo electrónico.
- La operación requiere una sesión autenticada.
- Si ocurre un error, se conserva el perfil anterior.
- La interfaz no accede directamente a Firebase Authentication.
- Cuando no existe un nombre personalizado, el menú muestra
  «Mi perfil» para evitar repetir el correo electrónico.

### Pruebas automatizadas

Se incorporaron 14 pruebas nuevas:

| Grupo | Cantidad |
|---|---:|
| Actualización del repositorio en memoria | 4 |
| Actualización mediante AuthBloc | 4 |
| Formulario de edición de perfil | 4 |
| Integración entre WalletHomePage y AuthBloc | 2 |
| **Total de pruebas nuevas** | **14** |

Las verificaciones incluyen conservación del UID, normalización del
nombre, rechazo de valores vacíos, manejo de errores, cancelación
del formulario y actualización de la interfaz sin cerrar sesión.

**Resultado de la rama:** 135 pruebas aprobadas y análisis estático
sin observaciones.

### Validación manual en Android

La aplicación se compiló e instaló en un emulador Android.
Se verificó lo siguiente:

- Acceso al menú de cuenta desde Wallet UNSAAC.
- Apertura del formulario «Editar perfil».
- Actualización del nombre visible.
- Actualización inmediata del saludo y la inicial del avatar.
- Conservación de la sesión durante la operación.
- Persistencia del nombre y de la sesión después de detener
  y volver a abrir el proceso de la aplicación.

La validación funcional se realizó con Firebase Authentication
configurado en el proyecto Wallet UNSAAC.

### Evidencias

Se obtuvieron capturas del menú de cuenta, del formulario de edición,
del nombre actualizado y de la aplicación después del reinicio.

Antes de incorporarlas al informe académico, se deben ocultar
las direcciones personales de correo electrónico.

### Alcance

Este reto modifica únicamente el perfil de autenticación.
Los movimientos financieros continúan utilizando el repositorio
de demostración de Wallet UNSAAC.

## Sesión 03 - Reto 3: Mensajes de sesión y expiración

### Objetivo

Mejorar la gestión de la sesión de autenticación, diferenciando un cierre voluntario de una interrupción inesperada e informando al usuario mediante mensajes comprensibles.

### Funcionalidades implementadas

- Mensajes opcionales en los estados de autenticación.
- Identificación de interrupciones inesperadas de sesión.
- Diferenciación entre cierre voluntario e interrupción inesperada.
- Presentación de un SnackBar con la acción «Volver a iniciar sesión».
- Retorno a la pantalla de acceso cuando se pierde la sesión.
- Pruebas unitarias del BLoC y prueba de widget para verificar el comportamiento de AuthGate.

### Seguridad y gestión de tokens

La aplicación no almacena manualmente los tokens de autenticación ni las contraseñas del usuario. Firebase Authentication se encarga de gestionar la persistencia, renovación y almacenamiento de las credenciales de sesión mediante su SDK.

Almacenar manualmente los tokens podría incrementar el riesgo de exposición, robo de credenciales y acceso no autorizado.

AuthBloc observa los cambios de autenticación mediante el repositorio y actualiza el estado de la aplicación. AuthGate reacciona a dichos estados para mostrar la interfaz correspondiente, sin acceder directamente a los tokens.

### Estrategia de pruebas

Las pruebas del BLoC verifican la gestión de las interrupciones de sesión sin depender de Firebase.

La prueba de widget utiliza MockBloc para simular una interrupción inesperada y comprobar:

- La transición de la billetera a la pantalla de acceso.
- La aparición del mensaje de sesión.
- La disponibilidad de la acción del SnackBar.
- La permanencia en la pantalla de acceso después de pulsar dicha acción.

Estas pruebas simulan la pérdida de sesión; no fuerzan la expiración de un token real de Firebase.

### Verificación de la integración S3

La rama temporal `codex/integracion-s3` reúne los tres retos de la Sesión 03.
La suite completa aprobó 148 pruebas y `flutter analyze --no-pub` no informó
problemas. El APK debug se compiló y se verificaron manualmente los flujos de
recuperación y perfil en Android. La pérdida de sesión se cubre mediante simulación.

Si una sesión se interrumpe mientras se actualiza el nombre del perfil,
una respuesta tardía, exitosa o fallida, no restaura el estado autenticado.
Dos pruebas de concurrencia cubren ambos resultados.

## Sesión 04: navegación protegida con GoRouter

La aplicación usa `MaterialApp.router` con `go_router: ^18.1.3` (versión
resuelta en `pubspec.lock`: 18.1.5). `AppRouter` se crea una vez junto a
`AuthBloc`, escucha sus cambios con `GoRouterRefreshStream` y libera ambos
recursos al cerrar `WalletApp`. Los repositorios y BLoC permanecen por encima
del router. El tema, la privacidad, el saldo y los movimientos conservan su
estado. Se mantiene `material_ui`.

| Ruta | Acceso | Contenido |
|---|---|---|
| `/splash` | Inicial | Espera la restauración de sesión. |
| `/login` y `/register` | Sin sesión | Acceso, recuperación y registro. |
| `/home` | Con sesión | Billetera y movimientos. |
| `/profile` | Con sesión | Identidad, edición y cierre de sesión. |
| `/settings` | Con sesión | Tercera pestaña con ajustes. |
| `/settings/:section` | Con sesión | Apariencia o Privacidad; parámetro inválido con salida segura. |
| `/movement/:id` | Con sesión | Detalle por ID del resumen completo. |
| Ruta desconocida | Todos | Error comprensible y salida segura. |

El guardián lleva las rutas privadas a `/login` cuando no existe sesión y las
rutas de acceso a `/home` cuando ya existe. Durante una operación mantiene la
vista actual; en el arranque muestra `/splash`. Una URL privada abierta sin
sesión se recupera tras iniciar sesión. Las rutas desconocidas muestran una
pantalla de error sin exponer excepciones internas. La navegación usa
`pushNamed` para registro y detalle, `pop` para volver cuando existe pila,
`go` para destinos de reemplazo y `goBranch` para cambiar entre Billetera,
Perfil y Ajustes. El shell usa `StatefulShellRoute.indexedStack` para conservar el scroll
y la selección de las pestañas.

Los mensajes de autenticación se muestran mediante un listener fuera del
guardián. La recuperación mantiene su confirmación genérica, la edición de
perfil actualiza saludo e inicial y la pérdida inesperada de sesión redirige
al acceso con la acción «Volver a iniciar sesión». Firebase gestiona los
tokens; la aplicación no los guarda manualmente. En modo local se puede crear
una cuenta temporal y probar el mismo guardián, sin Firebase.

`test/navigation_test.dart` contiene las cinco comprobaciones de la guía:
redirecciones de `/home` y `/login`, cierre desde `/profile`, detalle de
`tx-001` y ruta desconocida. `test/navigation_matrix_test.dart` cubre rutas
inválidas sin sesión, retorno a un detalle tras login, pestañas con scroll,
privacidad del detalle, ID inexistente e interrupción de sesión. Una prueba
adicional verifica el guardián en modo local. Las pruebas anteriores de
billetera inyectan un usuario simulado y conservan sus verificaciones.

La fase principal de navegación aprobó 159 pruebas automatizadas y análisis
estático sin problemas. La validación manual de Billetera, Perfil, detalle y
salida se documenta en los registros privados de evidencia, fuera de Git.

### Reto 1 de S4: enlace profundo al movimiento

Android registra el esquema `wallet` y el host `wallet` para abrir
`wallet://wallet/movement/tx-001` en `MainActivity`. Flutter entrega la URL a
GoRouter, que coincide con `/movement/:id`. El guardián exige sesión antes de
mostrar el detalle y conserva el destino para retomarlo tras el login.
Funciona tanto al iniciar la app como al recibir un enlace con la app abierta.
El ID debe existir en el resumen; uno desconocido muestra el estado vacío del
detalle. No se incluyen credenciales ni datos personales en la URL.

Prueba manual en Android con el APK instalado:

```bash
adb shell am start -W -a android.intent.action.VIEW \
  -c android.intent.category.BROWSABLE \
  -d 'wallet://wallet/movement/tx-001' \
  -p pe.edu.unsaac.wallet_unsaac
```

`test/deep_link_test.dart` cubre arranque y enlace externo, con y sin sesión.

### Reto 2 de S4: pérdida inesperada de sesión

`AuthBloc` observa `authStateChanges`. Si la fuente emite `null` después de
una sesión activa, marca una interrupción inesperada y entrega un mensaje
sin atribuir una causa concreta al token. `GoRouterRefreshStream` actualiza
el guardián: desde Perfil se abre Login y desaparecen los datos privados.
El `ScaffoldMessenger` de `WalletApp` presenta el aviso y la acción
«Volver a iniciar sesión» en la ruta nueva. Un cierre voluntario no muestra
ese aviso; después de reingresar se abre Billetera, sin recuperar el Perfil
que quedó protegido.

La prueba de navegación inyecta un stream controlado, emite `null` desde
Perfil y verifica el mensaje, la acción, la ausencia de datos privados y el
reingreso. Las pruebas del BLoC cubren además la distinción con cierre
voluntario y la respuesta tardía de una edición de perfil. Esta simulación
no fuerza la expiración real de un token de Firebase.

### Reto 3 de S4: Ajustes con parámetro

`StatefulShellRoute.indexedStack` incorpora Ajustes como tercera rama, junto
a Billetera y Perfil. `/settings` muestra las secciones Apariencia y
Privacidad; `/settings/:section` acepta `appearance` y `privacy`. La ruta
de sección se abre con `pushNamed` y vuelve con `pop` cuando hay pila. Una
entrada directa también puede volver a Ajustes. Un valor de sección no
reconocido muestra un estado de error comprensible y un botón de retorno.
Ambas rutas requieren sesión; el guardián conserva una URL directa durante
el login.

Apariencia reutiliza `ThemeCubit` para seleccionar el modo claro, oscuro o
del sistema. Privacidad reutiliza `PrivacyCubit`, de modo que ocultar importes
en Ajustes también los oculta en Billetera. Los cubits viven por encima del
router y el shell mantiene las tres ramas. `test/settings_navigation_test.dart`
verifica las pestañas, el parámetro, el retorno, la persistencia del estado,
el acceso protegido y el parámetro inválido.

### Matriz de accesos S4

| Estado | `/login`, `/register` | `/home`, `/profile`, `/movement/:id`, `/settings`, `/settings/:section` | Ruta desconocida |
|---|---|---|---|
| Restauración inicial pendiente | `/splash` mientras se resuelve la sesión | `/splash`, conservando el destino | Error de ruta |
| Sin sesión | Formularios disponibles | `/login`, conservando el destino para autenticar | Error de ruta con salida segura |
| Con sesión | `/home`; después de autenticar se prioriza un destino privado pendiente | Ruta solicitada | Error de ruta con salida segura |

Al perder una sesión activa desde una ruta privada, el guardián abre Login
con el aviso de interrupción y descarta el destino anterior. Un nuevo acceso
abre Billetera. Durante una operación de autenticación posterior al arranque,
`AuthLoading` mantiene la vista actual. Un error recuperable al cerrar sesión
conserva el perfil autenticado. Un ID de movimiento o sección inexistente
presenta su estado de error después de comprobar el acceso.

### Actualización del router y navegación

`GoRouterRefreshStream` adapta `AuthBloc.stream` a un `ChangeNotifier` usado
como `refreshListenable`. En cada emisión actualiza la información de sesión
recordada y llama a `notifyListeners`; GoRouter vuelve a evaluar `redirect`
sin recrear el router. `WalletApp` conserva una única instancia durante su
ciclo de vida y, al desmontarse, libera el router y cancela la suscripción.
Los mensajes se presentan fuera de `redirect`, después del cambio de ruta,
mediante el `ScaffoldMessenger` global. `AuthGate` queda para las pruebas
heredadas; no decide la navegación de `WalletApp`.

| Operación | Efecto | Uso en Wallet |
|---|---|---|
| `go` / `goNamed` | Sustituye la ubicación declarativa y su pila de rutas | Acceso, destino seguro y salida del error |
| `push` / `pushNamed` | Añade una página sobre la pila actual | Registro, detalle y sección de Ajustes |
| `pop` | Retira la página superior cuando puede volver | Registro, detalle y sección; sin pila se ofrece destino seguro |
| `goBranch` | Activa una rama y recupera su última ubicación | Billetera, Perfil y Ajustes |

### Verificación reproducible de S4

```bash
flutter analyze --no-pub
flutter test --no-pub test/navigation_test.dart test/navigation_matrix_test.dart test/deep_link_test.dart test/settings_navigation_test.dart test/local_guard_test.dart
flutter test --no-pub
flutter build apk --debug
```

La integración en `sesion-04` aprobó **167 pruebas**, con cero fallidas u
omitidas y análisis estático sin observaciones. El APK debug se compiló y se
comprobó en Pixel 4 con Android 15. Las pruebas previas de S3 se conservaron,
incluidas las dos que impiden restaurar una sesión con respuestas tardías de
una actualización de perfil.

| Pruebas | Comportamiento verificado |
|---|---|
| `test/navigation_test.dart` | Cinco casos base de acceso, perfil, detalle y ruta desconocida |
| `test/navigation_matrix_test.dart` | Destino tras login, scroll entre ramas, privacidad, ID inexistente e interrupción desde Perfil con reingreso |
| `test/deep_link_test.dart` | URI completo al iniciar la app y por canal de navegación, con y sin sesión |
| `test/settings_navigation_test.dart` | Tres ramas, parámetro, retorno, tema, privacidad compartida y acceso directo protegido |
| `test/local_guard_test.dart` | Guardián de sesión con repositorio local |
| `test/auth_session_interruption_bloc_test.dart` | Inicio sin sesión, salida voluntaria, pérdida inesperada y concurrencia con edición |

La comprobación manual confirmó `/home` y `/settings/privacy` sin sesión
mostrando Login, retorno a Privacidad después de autenticar, `/login` con
sesión mostrando Billetera, sección inválida y URL desconocida con errores
comprensibles. También se verificaron el enlace al movimiento con y sin sesión,
las tres pestañas, el tema oscuro y la privacidad aplicada a Billetera.
Las pruebas de interrupción de sesión son simuladas: no se provocó una
expiración real de token Firebase. Las evidencias se conservan fuera de Git.

### Alcance y persistencia

El modo de tema se guarda en preferencias locales. El estado de privacidad,
el color semilla y el estado de navegación se conservan durante la ejecución;
no se garantiza su restauración al terminar el proceso. `am force-stop`
detiene la app y no equivale a cerrar sesión: Firebase puede restaurarla al
arrancar. Para comprobar rutas sin sesión se debe cerrar sesión desde Perfil.
Al cierre de S4, los saldos y movimientos eran datos de demostración, sin
persistencia remota.
El guardián protege la navegación; la autorización de datos en un backend
requiere además controles propios del servidor.

### Lista de verificación D2 de S4

- [x] GoRouter incorporado con la versión exigida (`^18.1.3`, resuelta 18.1.5).
- [x] `MaterialApp.router`, providers por encima del router y recursos liberados.
- [x] Tabla de rutas y matriz de acceso documentadas.
- [x] Splash, Login, Registro, Perfil, detalle y error de ruta implementados.
- [x] `refreshListenable`, `go`, `push`, `pop` y `goBranch` explicados.
- [x] Tres ramas con estado conservado mediante `StatefulShellRoute.indexedStack`.
- [x] Recuperación de contraseña, edición de perfil y avisos S3 conservados.
- [x] Reto 1: enlace Android al movimiento, probado con y sin sesión.
- [x] Reto 2: pérdida de sesión simulada desde Perfil, aviso y reingreso verificados.
- [x] Reto 3: Ajustes con parámetro válido e inválido, pruebas y evidencia manual.
- [x] Análisis limpio, suite completa aprobada y APK debug compilado.
- [x] Verificaciones manuales revisadas; evidencias y documentos privados fuera de Git.
- [x] Uso de IA declarado y resultados reales distinguidos de simulaciones.

La implementación y sus tres retos están integrados en `sesion-04`.


## Sesión 05 — Taller D3: Cloud Firestore

La app utiliza `FirestoreWalletRepository` cuando Firebase está listo y
`InMemoryWalletRepository` en modo local. El contrato `WalletRepository`
conserva lectura, registro, edición, eliminación y limpieza, y agrega
`watchSummary()`. `MovementsBloc` administra el stream y descarta datos de
sesiones anteriores; `BalanceCubit` invalida lecturas pendientes al cambiar de
usuario. El dominio no importa Firestore.

### Modelo y mapeador

Ruta: `users/{uid}/transactions/{txId}`. El UID procede de Authentication y
el ID del movimiento del documento, sin duplicarlo como campo. La
subcolección facilita consultas aisladas y reglas por propietario.

| Campo | Tipo | Validación integrada |
|---|---|---|
| `title` | string | 1–120 caracteres |
| `category` | string | hasta 60 caracteres |
| `amount` | number | mayor que 0 y hasta 1 000 000 |
| `type` | string | `income` o `expense` |
| `date` | Timestamp | fecha del movimiento |
| `deletedAt` | Timestamp o null | null si está activo; fecha del servidor al borrar |
| `createdAt` | Timestamp | fecha del servidor al crear o migrar |
| `updatedAt` | Timestamp | fecha del servidor en cada escritura |
| `createdBy` | string | UID autenticado del autor original |

`MovementFirestoreMapper` traduce `DateTime` y `Timestamp`, reconstruye el
ID documental y tolera campos faltantes al leer. En el taller D3, la escritura
producía los cinco campos financieros; R2 añade `deletedAt` y R3 añade auditoría. Las reglas
rechazan escrituras malformadas.

### Seguridad, índice y caché

`firestore.rules` exige autenticación y UID igual al de la ruta. Solo el
dueño puede leer o escribir transacciones; crear y actualizar requieren
campos válidos y fechas del servidor. Una transacción borrada no admite nuevas
ediciones. El documento `users/{uid}` no puede borrarse desde el cliente.

| Operación | Propietario | Otro usuario | Sin sesión |
|---|---|---|---|
| Leer | Permitido | Denegado | Denegado |
| Crear | Permitido con campos y auditoría válidos | Denegado | Denegado |
| Actualizar activo | Permitido sin cambiar autor ni creación | Denegado | Denegado |
| Borrado lógico | Permitido con fecha del servidor | Denegado | Denegado |
| Eliminación física | Denegada | Denegada | Denegada |

`firestore.indexes.json` declara `transactions`: `type` ascendente y `date`
descendente. La consulta principal ordena por `date` y usa el índice de un
campo. La caché sin conexión no reemplaza reglas del servidor: una escritura
visible localmente puede seguir pendiente; solo la confirmación del servidor
acredita su persistencia.

### Verificación D3

Se añadieron pruebas de mapeo `DateTime`/`Timestamp`, ID documental, campos
faltantes, stream local, cambio A→B y escritura tardía. La última suite del
taller aprobó **173/173** pruebas reales (167 heredadas y 6 nuevas) y
`flutter analyze --no-pub` quedó limpio. El APK debug compiló. Con
autorización se desplegaron reglas e índice en `wallet-unsaac-fc514`. Las
capturas privadas verifican un movimiento persistente, otra cuenta vacía y
simulaciones permitida y denegadas, incluidos acceso sin sesión y dato
inválido. Las capturas y los PDF están fuera de Git.

- [x] Colección por usuario, mapper y repositorios reactivos.
- [x] Reglas de propiedad e índice publicados.
- [x] Pruebas, análisis, APK y verificaciones manuales del taller.

### Reto 1: consulta por rango mensual

`watchMonth(DateTime month)` devuelve un stream con los movimientos de
`[inicioDelMes, inicioDelMesSiguiente)`, ordenados por `date` descendente.
Los límites conservan la condición UTC o local del `DateTime` recibido; la
comparación usa instantes, por lo que también cubre diciembre→enero. La
implementación en memoria filtra y emite cambios relevantes; Firestore aplica
`date >= start`, `date < end` y `orderBy('date', descending: true)` sobre la
subcolección del UID autenticado.

Esta consulta filtra y ordena por un solo campo (`date`), así que usa el índice
automático de un campo; **no requiere un nuevo índice compuesto**. El índice
`type ASC, date DESC` del taller sigue reservado para una consulta combinada
por tipo y fecha. Ver [índices de Firestore](https://firebase.google.com/docs/firestore/query-data/index-overview)
y [orden de consultas](https://firebase.google.com/docs/firestore/query-data/order-limit-data).

Cuatro pruebas nuevas cubren límites inclusivo/exclusivo, salto de año, orden,
actualizaciones y edición que mueve un registro fuera del mes. La suite en
`sesion-05-reto-1` aprobó **177/177** pruebas reales y el análisis está limpio.
La interfaz mensual aún no se conecta a esta API; el alcance del reto es el
contrato y los dos repositorios. Tras integrarlo con R2, la consulta excluye
movimientos borrados y sus importes.

### Reto 2 de S5: borrado lógico (rama independiente)

Cada transacción puede tener `deletedAt` (`Timestamp` o `null`). Los documentos
anteriores sin este campo siguen activos. `removeMovement`, `softDelete` y
`clearMovements` marcan los documentos activos con fecha de eliminación;
`watchSummary` y `loadSummary` excluyen esas transacciones de la lista y los
totales. El ID documental permanece para una futura papelera o restauración.
El modo local aplica la misma regla y permite consultar `archivedMovements`.

Las reglas admiten el campo opcional y su tipo, permiten marcar como eliminado
solo un documento activo del propietario y deniegan la eliminación física.
Las reglas R2 se desplegaron con autorización y se verificaron con un ingreso
de S/ 13.37: el saldo disminuyó en esa cantidad y el mismo documento mantuvo
su ID con `deletedAt` convertido en Timestamp.

### Reto 3 de S5: auditoría de escrituras (rama independiente)

Las transacciones nuevas incorporan `createdAt`, `updatedAt` y `createdBy`.
Firestore genera ambas fechas con `FieldValue.serverTimestamp()` y el UID
procede de la sesión autenticada. El mapeador lee estos campos opcionales para
mantener compatibles los documentos D3 antiguos. En una edición normal se
envían los datos financieros, `deletedAt` y `updatedAt`; `createdAt` y `createdBy`
permanecen en el documento sin sobrescribirse.

En la primera edición o eliminación lógica de un documento antiguo sin auditoría se añaden los tres
campos. Su `createdAt` representa **la fecha de migración**, pues la fecha
histórica de creación no puede recuperarse con certeza. Los documentos con
metadatos parciales se rechazan en vez de inventar una autoría. Las reglas
exigen que las fechas nuevas coincidan con la hora del servidor y que el autor
sea el UID de la ruta autenticada; impiden cambiar `createdAt` o `createdBy`
después de su asignación. El cliente no debe elegir `createdBy`: un UID enviado
desde un formulario permitiría atribuir una escritura a otra persona.

La integración combina los tres retos con reglas que admiten tanto
`deletedAt` como los campos de auditoría. Las reglas integradas se desplegaron
con autorización al proyecto personal.

### Integración de S5

`watchMonth` filtra el mes y excluye los movimientos borrados mediante el mismo
resumen activo que `watchSummary`; por ello sus importes tampoco afectan el
saldo. Una eliminación individual o masiva registra `deletedAt` y `updatedAt`
con hora del servidor. Si el documento no tenía auditoría, añade `createdAt`
como fecha de migración y `createdBy` con el UID autenticado; si ya la tenía,
preserva ambas. La actualización usa una transacción para resolver lecturas
concurrentes al migrar documentos antiguos. Las reglas combinadas admiten los
nueve campos legítimos, permiten leer documentos antiguos y deniegan borrado
físico, autoría ajena y fechas de eliminación falsificadas.

La integración local pasó **188/188 pruebas**, `flutter analyze --no-pub` sin
observaciones y compilación de reglas en modo dry-run. El APK debug compiló con
el emulador apagado. Las capturas privadas posteriores muestran creación,
edición y borrado lógico del mismo documento, con autoría y fecha de creación
preservadas. El simulador de Console no permite introducir
`serverTimestamp()`; las denegaciones de autoría y creación se verifican con
el emulador local de reglas descrito a continuación.

### Pruebas locales de reglas

`rules-tests/firestore.rules.test.mjs` ejecuta las reglas actuales con
[Firebase Emulator Suite](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
y un proyecto `demo-*`. Cubre una creación y actualización válidas con
`serverTimestamp()`, el rechazo de cambios a `createdBy` y `createdAt`, el
borrado lógico que preserva autoría y la migración de un documento antiguo.
Una sexta prueba verifica la lectura ajena denegada y el rechazo de monto
negativo, tipo desconocido y campo extra. Las escrituras se quedan en el
emulador; este comando no publica reglas ni modifica la base de datos real.

Con Node 24.12+ y JDK 21+ disponibles, desde la raíz del repositorio:

```bash
npm ci --prefix rules-tests --no-audit --no-fund
JAVA_TOOL_OPTIONS='-Xmx768m' firebase emulators:exec --only firestore \
  --project demo-wallet-unsaac-s5-rules 'npm --prefix rules-tests test'
```

En Arch Linux, si el Java predeterminado es 17 y Android Studio está instalado
en `/opt/android-studio`, se puede seleccionar su JBR sin abrir el IDE:
`export JAVA_HOME=/opt/android-studio/jbr` y
`export PATH="$JAVA_HOME/bin:$PATH"`. La ejecución local de este conjunto
terminó con **6/6 pruebas aprobadas** tras incorporar los casos D3 de S6; el
emulador se detuvo al finalizar.

### Taller de sesión 06: CRUD reactivo

La pantalla usa un formulario modal compartido para crear y editar movimientos.
Valida título, categoría, monto y fecha antes de enviar el resultado al BLoC;
la edición conserva el ID y los metadatos de auditoría. La lista se reconstruye
desde el resumen del repositorio con `ListView.builder` y una clave por ID.
Cada baja exige confirmación y mantiene el borrado lógico. El estado vacío
ofrece la acción de crear, los errores muestran un mensaje con reintento y el
saldo permanece calculado por `WalletSummary`. `BlocConsumer` separa el
mensaje de error de la construcción, y `BlocSelector` observa el saldo.

Las reglas vigentes mantienen el aislamiento por UID y rechazan borrado físico,
monto negativo, tipo desconocido y campos adicionales. La prueba de reglas se
ejecutó en un proyecto local `demo-*`; el simulador de Console sirve para
comprobar lecturas simples. Las capturas académicas se guardan fuera de Git.

La verificación local del taller pasó **192/192 pruebas Flutter**, análisis sin
observaciones y **6/6 pruebas de reglas**. Los dos PDF del docente, prompts y
registros privados no forman parte del repositorio público.

Los estados de carga inicial y error con reintento se comprueban con un
repositorio controlado en `test/movement_loading_error_widget_test.dart`.
La prueba mantiene la primera lectura pendiente, comprueba el indicador y
luego entrega un resumen vacío; la otra provoca un fallo local, pulsa
«Reintentar» y verifica que la lectura se recupere. La prueba de eliminación
comprueba que «Cancelar» deja el movimiento intacto.

### Sesión 06, reto 1: actualización optimista

Al guardar una edición, `MovementsBloc` muestra inmediatamente el movimiento
actualizado y marca `isSyncing`; la pantalla presenta «Sincronizando...».
Las escrituras se ejecutan en orden, mientras las ediciones pendientes se
aplican sobre el último resumen confirmado. Una respuesta fallida retira solo
su edición pendiente y muestra el resumen confirmado con el error. Los
snapshots recibidos durante una escritura pendiente no se interpretan como
confirmación del servidor: Firestore puede emitir cambios locales antes de
aceptar o rechazar la operación. Tras una escritura válida, el resultado del
repositorio actualiza la base confirmada. Al cambiar de sesión se descartan
ediciones y respuestas de la sesión anterior.

Las pruebas del reto cubren cambio inmediato, indicador, confirmación,
rollback, ediciones consecutivas, ausencia de duplicados, emisión durante
una escritura pendiente y cambio de sesión. El stream del repositorio sigue
alimentando el resumen cuando no hay escrituras pendientes.

### Sesión 06, reto 2: búsqueda y filtros

La búsqueda se realiza en memoria sobre el resumen recibido del repositorio,
sin consulta adicional a Firestore ni índice nuevo. Coincide parcialmente con
título o categoría, ignora mayúsculas y espacios repetidos, y se combina con
los ChoiceChip existentes de Todos, Ingresos y Egresos. Solo se presentan
movimientos activos; el resumen y el saldo general conservan todos los datos
del período que entrega el repositorio. Limpiar el campo restaura la lista
según el filtro de tipo que permanezca seleccionado. Una billetera sin
movimientos muestra su estado vacío habitual; una búsqueda sin resultados
muestra un mensaje distinto.

Esta estrategia evita afirmar soporte de subcadenas arbitrarias en Firestore.
Su costo de filtrado crece con la cantidad de movimientos ya cargados en el
cliente. Para historiales grandes haría falta paginación o un índice de
búsqueda específico antes de ampliar el volumen consultado.

### Sesión 06, reto 3: papelera y restauración

El borrado lógico existente conserva el documento y su ID. Los repositorios
en memoria y Firestore implementan `TrashRepository` para observar la papelera,
consultarla y restaurar por ID. La ruta protegida `/trash` se abre desde el
menú de movimientos y muestra fecha de eliminación, estados de carga, error y
vacío, además de una acción explícita con confirmación visual.

En Firestore, la restauración usa una transacción que exige un documento
eliminado y cambia `deletedAt` a `null` y `updatedAt` al tiempo del servidor.
No reescribe los campos financieros ni `createdAt`/`createdBy`; los documentos
anteriores a la auditoría se completan al restaurar. Las reglas permiten esa
transición solo al propietario, con lista explícita de campos modificables, y
siguen denegando la eliminación física. La consulta de papelera usa el
`orderBy('date')` existente y filtra los eliminados en el cliente, sin índice
adicional. Para historiales grandes será necesaria paginación.

### Cierre técnico de sesión 06

La versión integrada conserva CRUD reactivo por UID, formulario validado,
confirmación de borrado, estados de carga/vacío/error, saldo calculado en el
dominio, lista con `ListView.builder` y `ValueKey`, y pruebas de Bloc y
widgets. El flujo sigue eventos del Bloc, repositorio, stream, estado y vista;
`BlocConsumer` atiende errores y `BlocSelector` limita reconstrucciones del
saldo y los filtros.

Los tres retos añaden actualización optimista con rollback, búsqueda local
combinada con filtros, y papelera con restauración del mismo documento. Las
reglas mantienen aislamiento por propietario, auditoría, rechazo de cambios
financieros indebidos durante restauración y prohibición de borrado físico.
Las reglas de restauración se publicaron en `wallet-unsaac-fc514` con
autorización; no se publicaron índices nuevos.

Verificación de la rama integrada `sesion-06`: `flutter analyze --no-pub`
sin observaciones, `flutter test --no-pub --concurrency=1` con **205/205**
pruebas aprobadas y Firebase Emulator Suite con **8/8** pruebas de reglas.
El APK debug compiló y la restauración se verificó en Android y Firestore:
el ID y la autoría se conservaron, `deletedAt` volvió a `null` y el saldo
recuperó el importe. Las capturas y registros académicos se conservan fuera
del repositorio.

## Sesión 07 — Taller REST y manejo de errores (D4)

El panel consulta el clima de Cusco bajo demanda. Después de los movimientos
y antes del estado de Firebase, «Consultar clima» inicia la petición. Durante
la carga se muestra progreso y se ignoran solicitudes duplicadas. El éxito
presenta temperatura, condición, viento y «Actualizar». El error ofrece
«Reintentar». Ninguna consulta se dispara al construir la pantalla.

### Servicio y arquitectura

Open-Meteo, GET https://api.open-meteo.com/v1/forecast con latitude=-13.5319,
longitude=-71.9675, current=temperature_2m,wind_speed_10m,weather_code y
timezone=America/Lima. Se construye la Uri con parámetros y Accept:
application/json. Para comprobar la estructura desde una terminal:

```bash
curl -fsS --max-time 8 'https://api.open-meteo.com/v1/forecast?latitude=-13.5319&longitude=-71.9675&current=temperature_2m,wind_speed_10m,weather_code&timezone=America%2FLima'
```

WeatherPanel crea WeatherBloc y administra el cierre del cliente HTTP.
Permite inyectar WeatherRepository. OpenMeteoWeatherRepository verifica el
estado antes de decodificar UTF-8 y JSON. OpenMeteoMapper valida current,
fecha, temperatura, viento y código WMO y entrega Weather. Así WeatherCard
solo interpreta estados del bloc. Los movimientos siguen su propio flujo
con MovementsBloc y Firestore. Un fallo meteorológico se muestra en la tarjeta
y el usuario puede seguir registrando movimientos.

Cada intento tiene 8 s de límite. Ante fallo de transporte, timeout o HTTP 5xx
se espera 400 ms antes del único reintento automático. Un 401 indica acceso
rechazado, un 404 recurso ausente y un JSON inválido respuesta inesperada.
Estos casos y otros errores desconocidos requieren intervención manual.
Reintentar inicia una consulta nueva con el mismo límite.

### Configuración y simulación

La URL se fija al compilar. Open-Meteo público funciona sin clave.
ApiConfig admite OPEN_METEO_API_KEY mediante --dart-define y añade Bearer
solo si hay valor. Evitar credenciales en Git, capturas y registros. Un valor
compilado puede extraerse del APK.

```bash
flutter build apk --debug --no-pub --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example
```

Este ejemplo requiere otro APK y simula un host inaccesible. Para recuperar
la URL se debe reinstalar una compilación normal. Con el APK normal basta
desactivar Wi-Fi y datos en Android, consultar, comprobar el error, restaurar
la red y pulsar Reintentar. Esto simula desconexión del dispositivo. Para
aislar el fallo al servicio se puede bloquear temporalmente solo
api.open-meteo.com en el DNS de prueba y retirar el bloqueo antes de reintentar.
Comprobar la sincronización de movimientos con red disponible.

### Lista D4

- [x] Servicio externo, transformación de JSON y estados de carga, éxito y error.
- [x] Reintento manual y automático acotado.
- [x] Configuración por --dart-define y separación de Firestore.
- [x] Procedimiento de simulación de servidor inaccesible documentado.
- [x] Pruebas con MockClient, repositorio falso, bloc y widget.
- [x] Evidencias 01 a 12 del taller verificadas por el estudiante (19 PNG privados).
- [ ] Revisión y confirmación personal de la declaración de IA (guía, p. 27).

Se utilizó Codex para revisar el material, implementar el taller, escribir
pruebas y ejecutar verificaciones. Quedan pendientes la revisión del estudiante
y la declaración personal de uso de IA para la entrega.

### Verificación automática del taller

- [x] flutter analyze --no-pub sin observaciones.
- [x] flutter test --no-pub --concurrency=1 con **221 aprobadas y 0 fallidas**.
  Se conservaron las 205 anteriores y se agregaron 8 de repositorio, 2 de bloc
  y 2 de tarjeta, más 4 regresiones del panel. Los dobles aíslan los resultados de la disponibilidad de la API.

El reto 1 se publicó en sesion-07-reto-1. El reto 2 parte de esa rama. El reto 3 integra la verificación autenticada en Ajustes.

### Ciclo de vida del clima en el panel

Antes, el ListView desmontaba WeatherPanel al alejarse de la tarjeta y
cerraba el cliente y el bloc. Al regresar se creaba otro WeatherInitial.
Ahora WalletHomePage coloca WeatherPanel por encima del Scaffold y del
BlocConsumer de movimientos. La lista reconstruye solo WeatherCard, que
lee el estado actual del mismo WeatherBloc. Al desmontar la página,
BlocProvider cierra el bloc y RepositoryProvider cierra el cliente HTTP.
El estado solo vive en memoria durante la vida del panel.

Las cuatro pruebas originales de weather_panel_test.dart comprueban el desmontaje
real de la tarjeta, el regreso con error o datos, un ingreso de S/ 50
con error meteorológico y una consulta pendiente que termina una sola vez.
El APK debug compiló correctamente. El estudiante verificó las evidencias
01 a 06. La evidencia 07 se repitió con la corrección y se logró
recuperar el clima sin reiniciar la aplicación.

### Cierre del taller D4

El estudiante verificó los estados inicial, carga, éxito, fallo y reintento,
la conservación del estado al desplazarse y al registrar un ingreso, y la
recuperación. Para aislar el fallo se rechazó temporalmente con iptables
el tráfico HTTPS a la IP de Open-Meteo. La regla contabilizó cuatro paquetes
y Firestore sincronizó los movimientos durante el bloqueo. Al retirar la
regla volvió a funcionar el clima. Fue una simulación local. Las capturas y
los registros se conservan en privado fuera de Git.

| Motivo | Mensaje para el usuario |
| --- | --- |
| Red | Sin conexión. Revisa tu red e inténtalo de nuevo. |
| Tiempo agotado | El servicio tardó demasiado. Inténtalo de nuevo. |
| 401 | El servicio rechazó el acceso. |
| 404 | No se encontró el recurso solicitado. |
| 5xx | El servicio externo no está disponible en este momento. |
| Formato inválido | La respuesta del servicio tiene un formato inesperado. |
| Otro | Ocurrió un error inesperado al consultar el clima. |

Datos meteorológicos de [Open-Meteo](https://open-meteo.com/), con
[licencia CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Se traduce el código meteorológico a una descripción en español.

## Sesión 07 · Reto 1 — Segunda fuente REST (guía de aplicación, p. 26)

En el panel, después del clima, pulsa **Consultar tipo de cambio**. La tarjeta
muestra cuántos soles corresponden a un dólar, la fecha de referencia de la
respuesta y el proveedor. Es una tasa referencial diaria. Las operaciones
bancarias pueden tener precios de compra y venta distintos. El saldo y los
importes de la billetera se mantienen en su moneda original.

### Origen, licencia y comprobación

Se eligió [Frankfurter v2](https://frankfurter.dev/) por su acceso HTTPS
sin clave, el par USD/PEN y la fecha explícita. Usa fuentes institucionales
y calcula tasas combinadas por defecto. La [documentación del proveedor](https://frankfurter.dev/#faq)
permite usar estas tasas combinadas incluso comercialmente y agradece la
atribución. Las cifras individuales de cada institución están sujetas a sus
propios términos. La [licencia MIT del software](https://github.com/lineofflight/frankfurter/blob/main/LICENSE)
corresponde al código del servidor. La API limita solicitudes para evitar abuso
y no establece cupos diarios o mensuales.

```bash
curl -fsS --max-time 8 https://api.frankfurter.dev/v2/rate/USD/PEN
```

La fecha procede de `date`, independiente de la hora del dispositivo. El mapeador
valida el par, la fecha de calendario y una tasa positiva y finita. Se muestran
cuatro decimales. El valor puede repetir la fecha en días sin nueva publicación.

### Diseño y errores

ApiConfig define el endpoint. FrankfurterRepository usa un cliente HTTP
inyectable y convierte el JSON con FrankfurterMapper en ExchangeRate.
ExchangeBloc depende del contrato ExchangeRepository. ExchangePanel está por
encima de la lista y del consumidor de movimientos. Cierra el cliente y el
BLoC al desmontarse. Cada fuente tiene su propio estado y sus propias acciones.
El desplazamiento y los cambios financieros no inician consultas.

Cada intento espera hasta 8 segundos. Los fallos de red, tiempo agotado y
5xx permiten una segunda petición tras 400 ms. Otros estados HTTP, incluido
429, y respuestas inválidas pasan directamente a error. Reintentar inicia
una nueva consulta manual. El BLoC ignora pulsaciones durante la carga.

### Verificación manual en Android confirmada por el estudiante

Las tarjetas comenzaron en estado inicial independiente. Al consultar a demanda
se vio el indicador de carga. La respuesta coincidió con el JSON de Frankfurter
`{"date":"2026-12-24","base":"USD","quote":"PEN","rate":3.4895}`.
Open-Meteo mostró 21.0 °C, llovizna y viento de 7.3 km/h.

Se desconectó globalmente el emulador. La tarjeta de cambio mostró el error
de Frankfurter y Reintentar, mientras se conservó el clima. Tras restaurar
la red, el ingreso «Prueba R1 REST» de S/ 20.00 elevó el saldo de S/ 963.90
a S/ 983.90. Los ingresos acumulados fueron S/ 1,611.90 y los egresos
S/ 628.00. El error de cambio persistió después de registrar el ingreso.
Al reintentar sin reiniciar se mostró 3.4890 PEN/USD con referencia 2026-12-24.
El contraste con JSON corresponde a la primera consulta. El registro financiero
se comprobó en pantalla. Las capturas permanecen fuera de Git.

La declaración personal de uso de IA queda pendiente de revisión del estudiante.

### Resultados automáticos del reto 1

- flutter pub get completado y flutter analyze --no-pub sin observaciones en 2.6 s.
- flutter test --no-pub --concurrency=1 con 238 aprobadas y 0 fallidas.
  Se conservaron 221 y se añadieron 14 con MockClient, una de secuencia
  del BLoC y dos del panel real. Cubren validación, timeout, red, códigos
  HTTP, reintentos y conservación de estado frente al desplazamiento y CRUD.
- flutter build apk --debug --no-pub produjo el APK debug.

## Sesión 07 · Reto 2 — Caché de la última respuesta

### Consigna y criterio

La guía de aplicación (p. 26) permite guardar la última respuesta válida en
SharedPreferences o en memoria. Pide que ante un fallo de red se vea el último
dato con la marca «desactualizado», un botón para reintentar, una prueba sin
red y la explicación de por qué se excluye la clave. El criterio es que el
usuario distinga el dato actual del recuperado de la caché.

### Decisiones de implementación

Se aplica a Open-Meteo para Cusco. Al pulsar Consultar clima, WeatherBloc
consulta primero el repositorio HTTP. Tras recibir una entidad válida, guarda
temperatura, viento, código WMO y hora de observación en una sola entrada de
SharedPreferencesAsync. PreferencesWeatherCache implementa el contrato
WeatherCache y vuelve a validar los campos con OpenMeteoMapper al leerlos.
Una respuesta errónea o inválida conserva el registro anterior.

La clave de API permite acceder a un servicio y no es necesaria para mostrar
el clima. SharedPreferences almacena preferencias locales que pueden leerse
en el dispositivo. Se excluyen credenciales, cabeceras, URL, identificadores
de cuenta y datos financieros. La API pública funciona sin clave.

La guía permite memoria, por lo que persistir entre aperturas es una decisión
del proyecto. Se guarda una sola observación pública de Cusco en el dispositivo,
sin vencimiento fijo. La fecha y hora corresponden a la medición del proveedor.
La antigüedad queda visible aunque la observación sea de otro día. El panel
empieza con consulta a demanda incluso al volver a abrir la aplicación.

Tras agotar el reintento automático ante desconexión, timeout o 5xx, el BLoC
busca primero la última lectura válida del panel y después la persistida.
WeatherStale muestra **Desactualizado · Último clima guardado**, la causa,
la observación y **Reintentar**. Sin copia válida se muestra el error original.
Un rechazo de acceso, un recurso ausente o un formato incorrecto mantienen
su diagnóstico específico. Un fallo de escritura local conserva la lectura
en memoria mientras el panel permanezca abierto.

Reintentar consulta la red. El éxito sustituye el registro y vuelve a mostrar
Actualizar sin la marca. WeatherPanel mantiene el BLoC sobre la lista y los
movimientos. Frankfurter y el registro financiero siguen sus propios flujos.

### Comprobación

Las pruebas usan MockClient y preferencias simuladas. Cubren desconexión con
y sin copia, reemplazo, corrupción, validación, recuperación manual y el panel
al desplazarse y registrar un ingreso. Las cinco evidencias se revisaron de forma privada
en ChatGPT. La declaración personal de uso de IA sigue pendiente de revisión
del estudiante.

### Resultados manuales del reto 2 en Android

| Evidencia | Resultado |
| --- | --- |
| 01 | Open-Meteo devolvió 20.4 °C, llovizna y viento de 7.7 km/h para Cusco, observación del 24/12/2026 a las 14:30. |
| 02 | Con el emulador desconectado se conservaron los valores y la hora. Se mostraron «Desactualizado · Último clima guardado», el error y Reintentar. |
| 03 | Tras el procedimiento de cierre y reapertura sin red se vieron los mismos datos desactualizados. La imagen acredita el estado final. El cierre del proceso se describe en el procedimiento. |
| 04 | Tras recuperar la conexión y reintentar se mostraron 20.6 °C, llovizna, viento de 7.7 km/h y hora 14:30. Desaparecieron la marca y el error, y volvió Actualizar. |
| 05 | La captura conjunta registra 247 pruebas aprobadas en 1 min 36 s y análisis sin observaciones en 3.9 s. |

La sustitución persistente de la lectura se cubrió mediante pruebas automáticas.
Quedó sin comprobar manualmente mediante una segunda desconexión.

Resultados del reto 2 con el emulador apagado:

- `flutter analyze --no-pub` sin observaciones en 3.9 s.
- `flutter test --no-pub --concurrency=1` con 247 aprobadas, 0 fallidas en
  1 min 36 s. Se mantienen las 238 anteriores y se suman 9.
- `flutter build apk --debug --no-pub` generó app-debug.apk. Gradle avisó
  de la futura migración de firebase_core a Kotlin integrado y se detuvo
  al finalizar la compilación.

## Sesión 07 · Reto 3 — Verificación de acceso autenticado

### Alcance de la guía

La guía de aplicación (p. 26, reto 3) exige una clave inyectada mediante
`--dart-define`, cabecera `Authorization: Bearer`, mensajes específicos para
401 y 403, y documentación de restricción y rotación. Se evalúa que la clave
quede fuera del repositorio y el error de credencial resulte claro. La p. 27
recoge los criterios transversales de D4, las evidencias y la declaración de IA.
El texto de estudio (pp. 8, 10–11 y 14–18) y la presentación (pp. 10 y 15–17)
orientan sobre secretos, reintentos acotados y pruebas.

### Decisiones de implementación

En **Ajustes → Acceso a GitHub**, pulsa **Verificar acceso**. La comprobación
es voluntaria e independiente de la sesión Firebase, el saldo, el clima y
USD/PEN. El proveedor y la ubicación de la tarjeta son decisiones del proyecto.
[GET /user](https://docs.github.com/en/rest/users/users#get-the-authenticated-user)
requiere autenticación y admite un token personal de permisos granulares
sin permisos adicionales. La app comprueba un ID positivo y descarta el perfil.
No almacena la identidad ni la credencial en las preferencias.

SettingsPage es propietaria del cliente HTTP y de AccessBloc, por encima de
la lista. El BLoC depende de AccessRepository. GithubAccessRepository usa HTTPS,
host y ruta fijos, GET, Accept de GitHub, User-Agent y autorización Bearer.
Desactiva redirecciones. El estado inicial espera una acción. Durante la carga
se ignoran consultas duplicadas. Un éxito muestra «Acceso verificado».
Se omiten los cuerpos de error y las excepciones originales en la interfaz.

| Resultado | Conducta |
| --- | --- |
| Credencial vacía o con espacios de control | Aviso local antes de enviar HTTP |
| 401 | Credencial inválida o vencida. Renovarla |
| 403 | Acceso denegado. Revisar permisos y políticas |
| 403 con cuota agotada o Retry-After, 429 | Esperar a que se restablezca la cuota |
| Red, timeout o 5xx | Hasta 8 s por intento y un único reintento tras 400 ms |
| Redirección, otro código o JSON inválido | Error sin repetición automática |

El botón Reintentar acceso inicia una nueva consulta con la configuración
compilada. Cambiar la clave requiere una nueva compilación.

### Configurar, restringir y rotar

ApiConfig lee GITHUB_TOKEN con String.fromEnvironment. El APK de desarrollo
por defecto permite comprobar la ausencia de configuración. Para el caso real
se inyecta GITHUB_TOKEN al compilar por [declaración de Dart](https://dart.dev/libraries/core/environment-declarations)
con `--dart-define`. Evita el valor literal en el historial del terminal. Flutter
también admite `--dart-define-from-file` con un archivo temporal privado fuera
del proyecto para definir la misma variable.

1. En GitHub, Settings → Developer settings → Personal access tokens →
   Fine-grained tokens, crea una credencial personal para esta práctica,
   con vencimiento breve, acceso únicamente a repositorios públicos de lectura
   y sin permisos adicionales de cuenta, organización o escritura.
2. Usa el token únicamente en una compilación local de confianza. Las variables
   de compilación pueden extraerse del APK. Evita publicar binarios, capturas
   de configuración, trazas HTTP o registros de compilación con credenciales.
   Una aplicación distribuida con secretos privilegiados requiere un servidor
   que los gestione.
3. Para rotar de forma programada, crea el reemplazo con restricciones iguales
   o menores, recompila, verifica el acceso y revoca el anterior en GitHub.
   Ante exposición, revoca inmediatamente el afectado antes de sustituirlo.
   Finalizada la práctica, revoca el token, recompila sin él y actualiza
   la aplicación conservando los datos.

[Administración de tokens](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens)
y [límites de uso](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api).

### Verificación

MockClient comprueba el envío de la cabecera y los estados HTTP sin conexión
a una cuenta. Los tests de BLoC y widget verifican la carga, los mensajes,
el reintento y la ausencia de información del perfil en pantalla. La revisión visual de las evidencias fue comunicada
por el estudiante. La declaración personal de uso de IA queda pendiente de
su revisión.

### Resultados de Android y alcance de las evidencias

| Caso | Resultado y alcance |
| --- | --- |
| 01 · Sin clave | «Falta configurar la credencial de GitHub.» y «Reintentar acceso». La validación local evita enviar la petición. |
| 02 · Servicio real | Compilación personal de 44.7 s con GITHUB_TOKEN inyectado desde un archivo efímero en /dev/shm. Se detuvo Gradle. «Acceso verificado» sin mostrar la credencial ni el perfil. |
| 03 · Sin red | Se desconectó el emulador. Aparecieron «No se pudo conectar. Comprueba tu conexión.» y «Reintentar acceso». |
| 04 · Recuperación | Al restablecer la red y reintentar apareció de nuevo «Acceso verificado». |
| 05 · Revocación | Tras revocar el token temporal en GitHub se observó un 401 real con «Credencial inválida o vencida. Renueva la credencial.» y «Reintentar acceso». |
| 06 · Pruebas | MockClient simuló 401 y 403 y se comprobó la recuperación manual en las pruebas de tarjeta. Los registros originales respaldan los resultados automáticos siguientes. |

Las capturas de éxito muestran el resultado de la interfaz. La prueba del
envío de la autorización y del tratamiento de HTTP 200 se hizo con un cliente
simulado. El caso 403 se verificó exclusivamente con MockClient. La práctica
de rotación llegó hasta la revocación y el rechazo posterior. La emisión y
validación de una nueva credencial quedan fuera de la comprobación realizada.

La inyección con `--dart-define` mantiene el valor fuera del código fuente,
pero una persona con acceso al APK puede extraerlo. En producción conviene
gestionar credenciales privilegiadas en un backend con acceso restringido,
auditoría y rotación, y entregar al cliente permisos de corta duración.
La compilación privada de la práctica se sustituyó en el entorno de desarrollo
por un APK debug sin credenciales REST.

Resultados automáticos del reto 3, con el emulador apagado y sin secreto real:

- `flutter analyze --no-pub` sin observaciones en 3.8 s.
- `flutter test --no-pub --concurrency=1` completó 264 pruebas en 1 min 44 s
  con 0 fallos. Se conservaron las 247 y se sumaron 17 casos del servicio.
- `flutter build apk --debug --no-pub` produjo el APK de depuración sin clave.
  Gradle se detuvo al terminar.

### Cierre de la sesión 07 · Matriz de verificación D4

| Parte | Comprobación funcional | Suite acumulada al completar cada parte |
| --- | --- | ---: |
| Taller | Open-Meteo para Cusco, JSON a dominio, estados y reintentos. El bloqueo HTTPS simulado permitió verificar la continuidad de Firestore. | 221 |
| Reto 1 | Frankfurter USD/PEN con fecha de referencia. Se registró un ingreso mientras persistía el error de cambio. | 238 |
| Reto 2 | SharedPreferencesAsync conservó la observación del clima. Desconexión, lectura marcada como desactualizada y recuperación manual. | 247 |
| Reto 3 | GitHub GET /user, inyección al compilar, consulta a demanda, desconexión y recuperación, rechazo real tras revocación y 403 simulado. | 264 |

Las tres consultas REST tienen repositorios y BLoC independientes. El CRUD
financiero usa su propio flujo con Firestore. Los registros externos quedan
fuera de los cálculos de saldo. Las evidencias privadas se conservan fuera
del repositorio. La revisión de la declaración de IA corresponde al estudiante.

En la verificación final independiente se ejecutaron en serie flutter clean,
flutter pub get, flutter analyze --no-pub (sin observaciones en 4.9 s) y
flutter test --no-pub --concurrency=1 (264 aprobadas y 0 fallidas en 1 min 49 s).
Estos resultados corresponden a la repetición de cierre. Los tiempos de las
evidencias originales se mantienen en cada apartado.

El APK debug se generó con `flutter build apk --debug --no-pub` en 95.9 s
después de limpiar los artefactos locales y recuperar dependencias, sin
definiciones privadas de GitHub ni de Open-Meteo. Gradle se detuvo al finalizar.
La instalación de esta recompilación en el dispositivo queda a cargo del
estudiante. La verificación anterior de acceso real usó la compilación privada.

## Sesión 08 · Taller principal — Panel financiero (D4)

El Panel permite ver cómo se distribuye el dinero por categoría y cómo
se comparan ingresos y egresos en los meses con movimientos. Con **Todos**
y **Todo el período**, el saldo debe coincidir con el del historial activo
completo. Al aplicar filtros, el saldo pasa a describir solo la selección.

### Origen y arquitectura

La rama local `sesion-08` parte de `sesion-07-reto-3` en
`144c3e592793298014510163a1d94630b1ad43e6`. El punto de partida pasó
el análisis y las 264 pruebas de la sesión 07. Se agregó únicamente
`fl_chart: ^1.3.0`. El bloqueo resolvió 1.3.2 con Flutter 3.50.1 y Dart
3.14.0. La configuración de Firebase y las reglas se conservaron.

- **Dominio**. `lib/features/dashboard/domain/entities/dashboard_data.dart`
  define DashboardFilter, CategoryTotal, MonthlyTotal, DashboardData y
  DashboardCalculator. Solo depende de entidades de la billetera y Dart.
- **Presentación**. DashboardPage selecciona el resumen completo del
  MovementsBloc de WalletApp mediante BlocSelector. Conserva sus filtros en la
  página. El indicador de carga cubre la primera lectura. Ante un error se
  muestra el mensaje y Reintentar vuelve a solicitar el resumen con
  MovementsStarted. Un filtro sin coincidencias conserva indicadores a cero,
  contador y un mensaje en lugar de gráficos sin significado.
- **Datos**. La sesión ya mantiene watchSummary en el BLoC compartido.
  El Panel recibe sus novedades, incluso las de edición, papelera y
  restauración. No abre otra escucha de Firestore. Sus datos son financieros.
  Open-Meteo, Frankfurter y la caché de clima siguen en Billetera. La
  comprobación de GitHub permanece en Ajustes.
- **Navegación**. AppRouter registra /dashboard en las rutas conocidas y
  protegidas de StatefulShellRoute.indexedStack. WalletShell mantiene
  0 Billetera, 1 Panel, 2 Perfil y 3 Ajustes. El ejemplo del docente usa tres
  ramas. Se mantuvo la cuarta del proyecto para conservar Ajustes. Los filtros
  sobreviven al cambio de pestaña mientras la página siga montada. La
  privacidad compartida oculta importes y gráficas.

### Cálculo y filtros

DashboardCalculator.build recibe WalletSummary y DashboardFilter. Excluye
movimientos con isDeleted, filtra por tipo y por fecha local y luego suma
en céntimos. El inicio es inclusivo a medianoche. El fin es exclusivo al
inicio del día siguiente, de modo que también se cuenta el último microsegundo
del último día elegido. El selector usa el mismo horizonte de años que el
formulario de la billetera. La X quita las fechas y conserva el tipo.
La búsqueda y el filtro de la lista de Billetera no acotan el resumen del Panel.

| Indicador | Cálculo en el conjunto seleccionado |
| --- | --- |
| Ingresos | Suma de importes de ingreso |
| Egresos | Suma de importes de egreso expresados en positivo |
| Saldo del período | Ingresos menos egresos. Puede ser negativo |
| Cantidad | Número de movimientos vigentes que cumplen ambos filtros |
| Participación de categoría | 100 × monto de categoría / (ingresos + egresos) |
| Mes | Par de totales de ingresos y egresos por año y mes con actividad |

**Distribución por categoría.** PieChart representa el volumen de dinero
movilizado. Usar el saldo como denominador daría porcentajes incorrectos
cuando hay egresos. El orden es descendente y los empates se resuelven por
nombre. Los sectores de 8 % o más muestran porcentaje redondeado. Los demás
siguen identificados en la leyenda con monto. Si hay más de seis categorías
se representan las cinco mayores y el resto agrupado, con detalle desplegable
y conservación de los totales.

**Comparación mensual.** BarChart muestra dos barras por mes, desde cero hasta
1.25 veces el máximo de ambas series. Un tipo ausente tiene valor cero.
Las etiquetas incluyen mes abreviado y año. El eje Y usa soles, con abreviaturas
para cantidades grandes. Las líneas horizontales facilitan la comparación.
En caso de muchos meses, desplaza el gráfico horizontalmente. Al tocar una
barra se muestra el importe. Las tarjetas usan el tema Material 3 y se colocan
en dos columnas cuando hay al menos 820 píxeles lógicos de ancho útil.

### Rendimiento y pruebas

El selector compara el resumen y el error. Una búsqueda en Billetera no
recalcula el panel. La página vuelve a calcular cuando cambia el resumen
o un filtro local. No se suman movimientos durante la animación de una tarjeta.
Se recorren n registros una vez y se ordenan c categorías y m meses en
O(n + c log c + m log m), con espacio auxiliar O(c + m). Las gráficas reciben
agregados. Para historiales muy largos todavía se dibujan todos los meses
con actividad en un área desplazable. No se añadieron isolates ni cachés.

Se probó el comportamiento en memoria, con tema oscuro y ancho compacto de
360 píxeles lógicos, nombres largos y 25 meses. La prueba de integración
cuenta las suscripciones y comprueba un único flujo al editar un importe,
mandar un movimiento a la papelera y restaurarlo. Se conservaron las pruebas
de Ajustes adaptando los índices al nuevo orden. Los resultados de widgets
no constituyen mediciones de fotogramas de Android.

### Evidencias y alcance académico

La guía de aplicación, pp. 6–24, describe el taller y las pp. 25–29 recogen
rendimiento, demostración, documentación y control de D4/E3. El texto de
estudio, pp. 7–24 y 26–30, desarrolla las reglas y las pruebas. La presentación,
diapositivas 5–13 y 16–19, resume el flujo y las evidencias.

- D4 técnico integra los servicios de S7 y el panel del taller. El estudiante
  terminó la revisión visual del taller en Pixel_4. El registro privado
  identifica las 18 imágenes del recorrido.
- El diagnóstico de fallo y recuperación se comprueba con un repositorio de
  prueba. El modo sin red de Firestore puede responder desde su caché.
  Las imágenes de un error real dependen de que ocurra el fallo.
- La medición de cuadros requiere un Android físico en profile para obtener
  datos representativos. El entorno de desarrollo de 8 GB dispone del AVD.
  Se deja pendiente el perfil de rendimiento en hardware físico.
- E3 corresponde al avance del proyecto integrador. Quedan por preparar y
  ensayar la demostración de cinco minutos, problema, usuario y ODS,
  arquitectura, reglas, evidencias y brechas con su plan de cierre.
- La declaración de uso de IA queda pendiente de revisión personal.
  Los retos de esta sesión se reservan para etapas posteriores.

### Verificación automática del taller de sesión 08

| Paso secuencial | Resultado |
| --- | --- |
| Dependencias y formato | flutter pub get y dart format sobre los ocho archivos Dart del taller |
| flutter analyze --no-pub | Sin observaciones, 4.0 s |
| flutter test --no-pub --concurrency=1 | 286 aprobadas, 0 fallidas en 1 min 49 s |
| flutter build apk --debug --no-pub | APK debug generado en 38.8 s sin definiciones REST privadas |
| Detención de Gradle | Un proceso detenido |
| Instalación por ADB | Pixel_4, arranque completo, actualización con -r y paquete comprobado. Emulador apagado al terminar |

Las 22 pruebas nuevas se distribuyen en 10 de dominio y 12 de widgets y
navegación. El total docente de referencia corresponde a otra base.
El APK se encuentra en `build/app/outputs/flutter-apk/app-debug.apk`.
Gradle advirtió sobre la migración futura de complementos Kotlin de Firebase.
La verificación automática de instalación no incluye el arranque visual de la
aplicación. El registro privado y la guía de capturas se guardan en
`../evidencias_sesion_08/taller/`.

### Cierre visual del taller principal en Pixel_4

| Verificación | Resultado observado |
| --- | --- |
| Todos y todo el período | 10 movimientos. S/ 1,611.90 de ingresos menos S/ 628.00 de egresos dieron S/ 983.90. La distribución sumó S/ 2,239.90. |
| Categorías | La agrupación de S/ 66.40 se desglosó en S/ 35.00 y S/ 31.40. |
| Filtros | 7 ingresos y 3 egresos. Del 1 al 30 de noviembre de 2026 se observaron cero movimientos e importes en cero. Quitar fechas recuperó el historial. |
| Ingreso y papelera | El ingreso de demostración de S/ 100.00 elevó el saldo a S/ 1,083.90 con 11 movimientos. En papelera volvió a S/ 983.90 y 10. El registro quedó restaurado, con S/ 1,083.90 y 11 movimientos al cierre. |
| Navegación y apariencia | El tipo y las fechas se conservaron al cambiar de pestaña. Se revisaron los temas claro y oscuro. |
| Sesión 07 | Open-Meteo mostró 12.1 °C y viento de 2.7 km/h. Frankfurter indicó 3.4891 PEN por USD. Ajustes avisó que faltaba configurar la credencial de GitHub, como corresponde a la compilación sin clave. |
| Control automático | 286 pruebas aprobadas, 0 fallidas y análisis sin observaciones. |

El caso de carga, fallo de lectura y recuperación se ejecutó en una prueba de
widget con un repositorio controlado. No se provocó un fallo manual de Firestore.
La medición de rendimiento en hardware físico, la sustentación E3 y la revisión
personal de la declaración de IA permanecen pendientes.

## Sesión 08 · Reto 1 — Saldo acumulado por día

La guía de aplicación, página 26, solicita una gráfica de líneas con
`LineChart`, una serie diaria calculada en el dominio, un estado vacío y
una prueba con datos conocidos. El texto de estudio (pp. 7–9, 17–23 y 26–28)
fundamenta el filtrado previo, la selección del gráfico y la separación de
cálculo y presentación. La presentación (diapositivas 5, 9–12 y 16–17)
resume el flujo de datos y su comprobación.

### Qué representa cada punto

**El saldo inicial de la selección es S/ 0.00.** El panel responde cuánto
aportan al saldo los movimientos incluidos en los filtros. Si se elige solo
un mes, los importes de meses previos quedan fuera. Con solo Ingresos, cada
día suma los ingresos. Con solo Egresos, las salidas se restan desde cero.
Únicamente con Todos y Todo el período el cierre coincide con el saldo histórico
global de movimientos activos.

Para cada fecha local con actividad, el neto diario es la suma de los ingresos
menos la suma de los egresos de ese día. El cierre es el cierre anterior más
ese neto. Un día con importes compensados genera un punto aunque su neto sea
cero. El indicador y la serie comparten la misma selección, incluido el día
final completo y la exclusión de los registros de la papelera.

Ejemplo de prueba unitaria con datos en memoria, independiente de las capturas
del taller:

| Fecha | Ingresos | Egresos | Neto del día | Cierre acumulado |
| --- | ---: | ---: | ---: | ---: |
| 31/12/2025 | 100.00 | 0.00 | 100.00 | 100.00 |
| 01/01/2026 | 5.00 | 120.00 | -115.00 | -15.00 |
| 03/01/2026 | 15.25 | 0.00 | 15.25 | 0.25 |

Si se selecciona solo enero de 2026, los cierres son -115.00 y -99.75.
El 02/01 carece de movimientos activos y no se dibuja un punto artificial.

### Integración y lectura

DashboardCalculator construye `DashboardData.byDay` en el mismo recorrido
que agrupa categorías y meses. Suma céntimos con signo, ordena las fechas y
acumula antes de convertir los cierres a soles. Para d fechas activas se
añaden O(d log d) de ordenación y O(d) de espacio. El MovementsBloc compartido
sigue siendo la única fuente financiera. El indicador y las tres gráficas
responden al mismo resumen.

Al final de Panel, DailyBalanceChart usa fl_chart existente. El eje horizontal
reserva un espacio por día con movimientos. La distancia entre dos puntos
representa su orden y puede abarcar varios días naturales. Las fechas exactas
se muestran en el eje y al tocar un punto junto al importe en soles. La escala
vertical incluye el cero, los saldos negativos y los positivos. Hay un margen
horizontal para que una selección de un día muestre un único punto. La serie
se puede desplazar horizontalmente si excede el ancho. En períodos vacíos se
conservan los indicadores en cero y el aviso del taller. Al ocultar importes
se retiran también la línea y sus valores interactivos.

El estudiante completó la revisión visual de la línea. Permanecen pendientes el rendimiento en dispositivo físico y la declaración personal de IA.

### Validación automática de la línea de saldo

- Se reutilizó fl_chart del taller. El archivo de bloqueo y pubspec.yaml
  permanecieron intactos. Se aplicó dart format a los cinco archivos Dart
  del reto.
- `flutter analyze --no-pub` terminó sin observaciones en 4.2 s.
- `flutter test --no-pub --concurrency=1` pasó 298 pruebas, con 0 fallos
  en 1 min 19 s. Se conservaron las 286 anteriores y se agregaron 7 casos
  de cálculo y 5 de widget. La suite cubre fechas desordenadas, cambio de año,
  neto cero, importes negativos, tipos, límites inclusivos, papelera, intervalos
  vacíos, consulta del valor del punto, edición, restauración y privacidad.
- `flutter build apk --debug --no-pub` terminó en 29.7 s con el emulador
  apagado y sin inyectar credenciales REST. Se detuvo Gradle antes de iniciar
  Pixel_4. Las advertencias de migración a Kotlin integrado corresponden a
  complementos anteriores de Firebase.
- Evidencias privadas y guía de revisión en `../evidencias_sesion_08/reto_1/`.
  El estudiante revisará las fechas y los importes en Android antes de
  autorizar el cierre del reto.

### Reto 1 · Corrección posterior a la revisión visual

**Fallo de estado reproducido.** En el Panel con más de seis categorías,
desplazarse, filtrar hasta que desaparezca el detalle y regresar a Todos
podía provocar una pantalla roja. La posición del scroll de la página se
guarda como double. El ExpansionTile de las categorías compartía la misma
ruta de PageStorage y al montarse de nuevo intentaba leer esa posición como
bool?. Una prueba ejecutada antes de la corrección reprodujo la excepción en
_ExpansibleState.initState (expansible.dart:391 en el SDK empleado).

El detalle y los desplazamientos horizontales mensual y diario ahora tienen
PageStorageKey distintas bajo dashboard_scroll. La prueba alterna filtros,
expande el detalle y verifica su conservación al volver. Las animaciones
de fl_chart ya usaban Duration.zero. El fallo se reprodujo al montar el
desplegable con ese ajuste y se corrigió separando los estados.

**Legibilidad de Saldo acumulado por día.** La escala anterior repartía el
rango en cuatro intervalos casi exactos, lo que producía pasos de 270.98
para el ejemplo visual. Ahora se elige un paso de 1, 2, 2.5, 5 o 10 veces
una potencia de diez, con resolución mínima de un céntimo. Se reserva medio
paso adicional en ambos extremos después de redondear los límites hacia
afuera. Se omiten los títulos de esos límites auxiliares. Para S/ 1,083.90
el paso es S/ 250. La etiqueta emergente conserva el importe exacto a dos
decimales. Los ejes miden el texto del tema, las fechas disponen de una celda
centrada por día y la serie larga conserva desplazamiento. Se limita el ancho
de la etiqueta emergente y se ajusta dentro del área en ambas direcciones.

El ajuste modifica dashboard_charts.dart y dashboard_page_test.dart, además
del README y el registro privado. El dominio, los filtros y la suscripción
compartida del reto mantienen su comportamiento. Las capturas originales
documentan el recorrido. La toma 02b corresponde al ajuste visual revisado en Android.

| Comprobación local del ajuste | Resultado |
| --- | --- |
| Formato y análisis | Dos archivos Dart formateados. Sin observaciones en 3.9 s |
| Suite secuencial | 305 aprobadas, 0 fallidas en 1 min 20 s. Se mantienen las 298 y se suman 7 verificaciones de widget |
| Cobertura añadida | Colisión de estado, cierre único, tres cierres, cero, negativos, signos mixtos y 45 días a 360 píxeles lógicos |
| APK debug | Compilación sin credenciales REST privadas en 29.1 s. Gradle detenido antes del arranque del AVD |

El reto 1 se publicó en sesion-08-reto-1.

### Cierre visual del reto 1 (revisión del estudiante)

Se confirmaron 11 movimientos, ingresos S/ 1,711.90 y egresos S/ 628.00.
Los cierres del 08, 24 y 25 de diciembre de 2026 fueron S/ 878.90,
S/ 983.90 y S/ 1,083.90. El 24 aportó S/ 105.00 netos. Por tipo los
cierres fueron S/ 1,711.90 y -S/ 628.00. Del 24 al 25 hubo cuatro operaciones
con cierres de S/ 105.00 y S/ 205.00. Noviembre vacío mostró ceros sin gráficas.
Editar temporalmente el ingreso del 25 de 100 a 150 llevó el saldo a S/ 1,133.90.
Se restauró el original y volvió a S/ 1,083.90. Privacidad ocultó cifras y
gráficas. Fechas y etiquetas fueron legibles en ambos temas.

La toma 02b sustituye a 02 y muestra la línea corregida. La incidencia de
PageStorage se validó por regresión automática. No se confirmó la repetición
manual específica del fallo. La evidencia 13 respalda las 305 pruebas y el análisis.
La revisión personal de IA sigue pendiente.

## Sesión 08 · Reto 2 — Comparación con el mes anterior

La guía de aplicación, p. 26, pide calcular el cambio porcentual de egresos,
mostrar dirección y porcentaje, manejar la base cero y probar el cálculo.

En Panel, **Variación de egresos** compara el mes de la fecha final del
filtro (el actual si no hay rango) con el mes calendario inmediatamente
anterior. El importe de referencia considera ese mes completo, aun cuando
quede fuera del rango. El numerador toma únicamente los egresos activos
del mes de referencia incluidos en la selección. Si eliges parte de un mes,
la comparación es parcial frente al mes previo completo. Las dos fechas y
los dos importes se muestran en orden actual y anterior. Los totales y las
gráficas conservan el intervalo completo seleccionado.

DashboardCalculator aprovecha el resumen de MovementsBloc y acumula céntimos
sin iniciar lecturas adicionales. ExpenseComparison calcula
100 × (egreso actual − egreso anterior) / egreso anterior. Por ejemplo, de
100 a 120 se muestra ↑ +20.00 %, de 100 a 70 se muestra ↓ -30.00 % y de
100 a cero resulta -100.00 %. Para valores iguales aparece una raya con
0.00 %, incluso con ambos en cero por convención. Con base cero y gasto
positivo aparece «Sin base de comparación». La tarjeta se oculta en
privacidad, con solo ingresos o sin movimientos. Los colores proceden del tema.

Las pruebas de dominio comprueban cambios de año, papelera, límites, base
cero y filtros. Las de interfaz cubren flechas, privacidad y selección de
fechas. El estudiante confirmó la revisión visual. La declaración personal de IA queda pendiente.

### Comprobaciones locales del reto 2

- Análisis limpio en 4.3 s. Suite completa secuencial: 316 aprobadas y 0
  fallidas en 2 min 16 s (305 conservadas y 11 nuevas). git diff --check limpio.
- APK debug generado en 45.8 s sin credenciales REST privadas. Gradle detenido.
  Se actualizó Pixel_4 mediante ADB con -r y se conservó la primera instalación.
  El AVD se apagó después de comprobar el paquete. Las capturas aún corresponden
  al estudiante. Registros privados en ../evidencias_sesion_08/reto_2/.

### Cierre visual del reto 2

01 y 02: diciembre 2026 registró S/ 628.00 frente a noviembre con S/ 0.00,
sin división por cero. 03: el 01/01/2027 sin egresos frente a diciembre completo
mostró -100.00 %. Faltaron datos para 04, el aumento de +20 % se comprobó
automáticamente. 05: solo ingresos ocultó la comparación. 06: privacidad
ocultó importes, comparación y gráficas. 07: se mantuvo el rango en tema claro.
08: noviembre vacío mostró ceros sin gráficas. 09: 316 aprobadas, análisis
limpio en 4.3 s y compilación exitosa en 45.8 s.

## Sesión 08 · Reto 3 — Exportar el resumen a CSV

Guía de aplicación, p. 26. En Panel, **Copiar resumen CSV** solicita
confirmación antes de reemplazar el portapapeles del sistema. Cancelar deja
el contenido anterior intacto. Se eligió la alternativa de copia que permite
la guía para evitar una dependencia adicional y archivos financieros residuales.
No requiere permisos de almacenamiento.

DashboardCalculator prepara los totales del resumen activo con los filtros
de tipo y fecha. El botón usa el mismo DashboardData que reciben los gráficos.
DashboardCsv transforma byCategory, no los sectores agrupados, en dos columnas
Categoría y Total. Todos suma ingresos y egresos por volumen, con importes
positivos. Para exportar solo gastos selecciona Egresos. El CSV usa coma,
punto decimal, dos decimales en soles sin símbolo monetario y registros CRLF.
Los nombres se entrecomillan, las comillas se duplican y las categorías que
podrían interpretarse como fórmulas reciben un apóstrofo inicial defensivo.
La copia es texto. Para crear un archivo, pega en un editor privado y guarda
en UTF-8 con extensión .csv. Al importarlo usa la coma como separador y el
punto decimal. Algunos editores adaptan los saltos de línea o el apóstrofo.

El BlocSelector y MovementsBloc siguen suministrando el resumen. No hay
consultas adicionales ni cambios de datos. La aplicación omite el botón en
privacidad, vacío, carga y error. Si cambia el resumen antes de confirmar,
se cancela la copia. La confirmación y los mensajes usan el tema de la app.

Solo se incluyen nombres de categoría y sumas. Deben excluirse identificadores
personales y de documentos, cuentas, usuarios, conceptos de operaciones,
fechas individuales, registros de papelera, datos de auditoría, tokens,
credenciales y respuestas REST. Las categorías introducidas por el usuario
pueden contener datos privados. Revísalas antes de copiar. Otras aplicaciones
o el historial del sistema pueden leer la copia. Activar privacidad después
de copiar no elimina el contenido anterior. Reemplázalo al terminar con texto
inocuo y revisa el historial de portapapeles y sincronización del anfitrión.

El estudiante confirmó la revisión visual. La declaración personal de IA queda pendiente.

### Validación automática del reto 3

Se ejecutaron flutter pub get, formato de los cuatro archivos Dart cambiados,
git diff --check y análisis estático sin observaciones en 3.3 s. Con concurrencia
1 se aprobaron las 316 pruebas anteriores más 4 de formato y 2 de widgets:
322 aprobadas y 0 fallidas en 1 min 45 s. El APK debug se generó en 42.4 s.
Se detuvo Gradle antes del arranque del AVD. La copia se comprobó en Android. Guía privada en ../evidencias_sesion_08/reto_3/.


### Cierre manual del reto 3

El estudiante validó las diez evidencias. Con 11 movimientos, ingresos de
S/ 1,711.90 y egresos de S/ 628.00, el saldo fue S/ 1,083.90. Tras el aviso
de privacidad y la confirmación, Android mostró «Resumen CSV copiado».
Las siete categorías sumaron S/ 2,339.90 de volumen. Con Egresos se obtuvo
solo servicio por S/ 628.00. Del 24 al 25 de diciembre de 2026 se exportaron
Trabajo S/ 100.00, Otros S/ 70.00 y otros S/ 35.00, en total S/ 205.00.
Se conserva la distinción entre mayúsculas y minúsculas.

En la primera comprobación de egresos se vio contenido anterior del
portapapeles. La repetición dio el resultado correcto. La causa quedó
indeterminada y se mantuvo la implementación. Las tomas definitivas de CSV,
egresos e intervalo proceden del portapapeles de Android en Pixel_4.

Con privacidad se ocultaron importes, comparación, gráficas y exportación.
Noviembre de 2026 mostró indicadores en cero sin botón de copia. El diálogo
se adaptó al tema claro. La evidencia de consola coincide con los registros
automáticos anteriores. La exportación copia texto CSV al portapapeles.
Guardar un archivo requiere una acción posterior del usuario.

### Sesión 08 · Balance técnico y manual

| Etapa | Pruebas acumuladas | Alcance y límites |
| --- | ---: | --- |
| Taller | 286 | Indicadores, categorías, barras mensuales, filtros y CRUD revisados. Fallo de lectura y recuperación cubiertos con repositorio de prueba. |
| Reto 1 | 305 | Cierres diarios y temas revisados. Claves independientes de PageStorage verificadas por regresión automática. Sin confirmación del recorrido manual específico tras corregirlo. |
| Reto 2 | 316 | Base cero y descenso de 100 % observados. El aumento de 20 % se validó automáticamente. Faltaron datos para una captura manual del incremento. |
| Reto 3 | 322 | CSV por categoría en el portapapeles, filtros y privacidad comprobados. La primera lectura de egresos requirió repetir la consulta. |

Se mantienen fuera de Git los registros y las imágenes privadas. La medición
en dispositivo físico, la sustentación E3 y la revisión personal de la
declaración de IA siguen pendientes.

## Sesión 09 · Taller de pruebas, rendimiento y seguridad (D5)

La guía de aplicación (pp. 6–16 y 18) organiza 16 pasos. La base publicada
de S8 pasó de 322 a **332 pruebas de anfitrión**. Las 89 del ejemplo pertenecen
al repositorio de clase. La guía de 21 páginas y el texto de 23 se pudieron
consultar. La presentación local tiene referencias PDF dañadas y se requiere
una copia legible para contrastarla.

1. Se comprobó el punto de partida sesion-08-reto-3 y su referencia publicada.
2. Se mantuvo bloc_test y se añadieron mocktail e integration_test del SDK.
3. AuthBloc: acceso correcto, credenciales rechazadas, restauración por flujo
   y salida, comprobando llamadas al repositorio.
4. WeatherBloc: éxito y timeout de dominio sin copia previa. Se mantienen las
   regresiones de caché, reintento HTTP y privacidad.
5. Filtro vacío, saldo negativo, mensajes de todos los motivos y mensaje
   de red preservado. Estos casos usan datos aislados.
6. Se ejecutaron flutter analyze --no-pub y flutter test --no-pub --coverage
   --concurrency=1 (332 aprobadas, 0 fallidas).
7. Flujo Android real en Pixel_4 debug. WalletApp recibe identidad de prueba,
   un ingreso sintético de S/ 50 en memoria y Firebase sin configurar.
   Se inició sesión por formulario, se accedió a Billetera y se abrió Panel
   para localizar y desplazar a PieChart y BarChart. Flutter Drive informó
   éxito. La validación de credenciales reales en Firebase queda fuera del caso.
   Utilizar un AVD de práctica. Nunca distribuir el APK del flujo de prueba.
8. [Cobertura](docs/cobertura.md): 2,728 de 3,105 líneas (87.86 %).
9. [Informe de rendimiento](docs/informe_rendimiento.md): limitación del AVD
   y protocolo para equipo físico. Se incorporaron mediciones de Android físico.
10. Se revisaron selectores, listas y coste sin introducir optimizaciones sin medir.
11. [Seguridad](docs/seguridad.md): controles y límites de la inspección local.
12. Ofuscación, custodia de símbolos y límites documentados en seguridad.
13. Se registró el flujo de perfilado y los datos que faltan.
14. Revisión independiente recibida el 27/12/2026. Ver contraste al final.
15. Se documentaron resultados y tres hallazgos priorizados. Los registros
    privados se conservan en ../evidencias_sesion_09/taller/.
16. D5 cerrado por el autor tras la revisión inicial y las regresiones. La
    declaración de IA corresponde al estudiante. Codex asistió en la lectura,
    implementación, pruebas, ejecución y redacción. No se atribuye al estudiante
    la ejecución automatizada ni la revisión por pares.

### Reproducción con memoria limitada

Con el emulador apagado, desde el repositorio:

```bash
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --coverage --concurrency=1
flutter build apk --debug --no-pub -t integration_test/app_test.dart
(cd android && ./gradlew --stop)
```

Arranca el dispositivo de pruebas, verifica su nombre y adapta el serial.
El controlador mantiene la instalación para evitar desinstalar al salir.

```bash
flutter drive --debug --no-pub -d emulator-5554 --keep-app-running --use-application-binary=build/app/outputs/flutter-apk/app-debug.apk --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart
```

Apaga el AVD antes de recompilar la aplicación normal con
`flutter build apk --debug --no-pub -t lib/main.dart`. Detén Gradle al terminar.

## Sesión 09 · Reto 1 · Reglas aisladas

Se reutiliza rules-tests de S5/S6. Requiere Node compatible con el bloqueo
npm, firebase-tools, JDK 21 o superior, @firebase/rules-unit-testing y puerto
local 8080 libre. En Arch el JDK 17 de consola fue rechazado. Se usó el
runtime incluido con Android Studio sin iniciar el IDE ni cambiar Java global.

```bash
export JAVA_HOME=/opt/android-studio/jbr
export PATH="$JAVA_HOME/bin:$PATH"
npm ci --prefix rules-tests
JAVA_TOOL_OPTIONS=-Xmx768m firebase emulators:exec --only firestore --project demo-wallet-unsaac-s5-rules 'npm --prefix rules-tests test'
```

Si node_modules ya está instalado con el lock vigente basta ejecutar la última
línea con el JDK indicado. En el taller se ejecutaron 12 casos con éxito, 0 fallos y
apagado controlado del emulador Firestore. Los ocho casos previos de auditoría,
papelera y validación se complementan con lectura propia frente a lectura
ajena, acceso anónimo, tipos inválidos y listado y modificación entre cuentas.
Las lecturas fuerzan origen servidor del emulador. Solo se usa el proyecto demo.
La comprobación manual anterior observó el flujo de la interfaz y sincronización.
Ahora se reproducen permisos negativos con identidades sintéticas y reglas
locales. El despliegue posterior y su cotejo figuran en seguridad.

## Sesión 09 · Reto 2 · Benchmark reproducible

Ejecuta `flutter test --no-pub --concurrency=1 -r expanded benchmark/dashboard_benchmark.dart`.
La calculadora del proyecto se llama DashboardCalculator.build y ya incorpora
el saldo diario y la comparación de egresos. [Método y tabla](docs/informe_rendimiento.md).
Para 1,000 y 10,000 registros las medianas directas fueron 5.256 y 51.991 ms.
compute tardó 5.959 y 55.291 ms. Se comprobó equivalencia en memoria.
Se conserva el cálculo directo hasta medir fluidez en Android físico.

## Sesión 09 · Reto 3 · Escaneo preventivo y cierre local

```bash
gitleaks git --log-opts=--all --redact=100 .
gitleaks dir --redact=100 .
gitleaks git --staged --redact=100 .
```

Gitleaks 8.24.3 encontró una coincidencia histórica de configuración pública
Firebase y tres en el directorio correspondientes a la misma clave cliente.
Los documentos de servicio privados permanecen excluidos. El hallazgo
de prueba del scanner complementario corresponde a una entrada sintética.
[Revisión y medidas de respuesta](docs/seguridad.md). No se identificó
una credencial privilegiada que exigiera rotar o reescribir el historial.

| Etapa S9 | Evidencia técnica |
| --- | --- |
| Taller | 332 pruebas, diez nuevas, cobertura de líneas y flujo Android de demostración ejecutado |
| Reto 1 | 12 pruebas Firestore contra emulador aislado |
| Reto 2 | Benchmark en Linux, dos cargas y dos caminos equivalentes |
| Reto 3 | Historial, árbol e índice revisados antes de publicar, APK debug normal con entrada lib/main.dart |

Se mantuvieron los registros fuera de Git. El taller y los retos no acreditan
por sí solos la sustentación. La captura del Panel en debug no reemplaza la
medición en modo profile. El cierre posterior documenta la revisión por pares, el cotejo de reglas y el alcance de la inspección de API. La declaración personal corresponde al estudiante.

Resultado de instalación: APK debug normal compilado en 35.9 s y actualizado mediante ADB con -r en Pixel_4. Se comprobó el paquete y se conservó la fecha de primera instalación. Gradle y AVD detenidos. Las validaciones personales de release y revisión D5 continúan pendientes.


### Sesión 09 · Actualización de evidencias del 26/12/2026

El estudiante perfiló el Panel en Nubia Neo 3 GT 5G con 11 movimientos.
En la base, 1830 de 1832 cuadros cumplieron ambos presupuestos individuales
(99,89 %). Con seguimiento avanzado hubo cinco excesos de UI en 1315 cuadros.
Raster permaneció dentro de 16,67 ms en ambas muestras. Los recorridos fueron
distintos. [Mediciones, método y límites](docs/informe_rendimiento.md).

Antes del cierre se registraron 332/332 pruebas, integración Android 2/2, análisis limpio,
2728/3105 líneas (87,86 %), reglas locales 12/12, mediciones de Linux
directo y compute, auditoría Gitleaks 8.24.3, instalación debug en Pixel_4 y
cuatro ramas publicadas. Las evidencias privadas incluyen 17 PNG y 5 JSON.
Se omitió la vista general 04 de DevTools por contener información de conexión.
Este registro precede al contraste del 27/12. La declaración de IA sigue a cargo del estudiante.

## Sesión 09 · Cierre técnico local

La revisión del 27/12/2026 sobre `fe16bd641f81cb66c85fc57fac41a1d77f944852` fue validada por la revisora con asistencia de Claude y Claude Code. En Windows 11, Core i7-1165G7 y 11,8 GiB, Flutter 3.47.5 y Dart 3.13.4, el análisis terminó limpio en 46,3 s. Pasaron 332 pruebas en 5:23 y 12 de reglas, sin fallos. Cambiaron dependencias transitivas respecto de Linux. La revisora no repitió integración ni cobertura. Sus cuatro experimentos Flutter y dos de reglas pasaron al detectar los defectos en la base aislada. Ningún hallazgo crítico.

| Hallazgo y prioridad | Reproducción y causa | Cambio y comprobación local |
|---|---|---|
| R-01 media | StateError escapaba de on Exception. La edición sintética quedaba en 99 con sincronización activa, ignoraba datos posteriores y fallaba una segunda restauración. El Panel descartaba el resumen. | WalletException en mapeador y repositorios. MovementsBloc separa datos confirmados y pendientes, serializa ediciones y descarta respuestas de otra sesión. TrashPage bloquea por ID y DashboardPage conserva el resumen ante escritura fallida. Siete casos en test/revision_cierre_test.dart con repositorios en memoria, incluidos rechazo, recuperación, concurrencia, sesión y restauración. |
| R-02 media | La lista anidada con shrinkWrap medía todas las filas. | WalletHomePage usa CustomScrollView y SliverList con claves e índices por ID y privacidad compartida. En 800 × 1600 a escala 1, 500 → 12 filas iniciales, 488 menos (97,6 %). Se comprobó desplazamiento, presencia de acciones, búsqueda, privacidad y filtro. Medición de widgets, sin estimar FPS. |
| R-03 baja | El propietario podía guardar campos arbitrarios en users/{uid}. Terceros y anónimos estaban bloqueados. | firestore.rules deniega el padre. rules-tests/firestore.rules.test.mjs verifica aislamiento, transacciones, límites y autoría en demo. El autor desplegó la corrección en producción. |

**Cierre de la sesión 09.** Se conserva la revisión inicial por pares. El autor validó las correcciones de R-01, R-02 y R-03 con pruebas de regresión y decidió cerrar la sesión sin solicitar una segunda revisión independiente. La revisora evaluó únicamente la versión original.
Las pruebas de la revisora detectan defectos en la versión original. Para repetir el contraste ejecutar
`flutter test --concurrency=1 test/revision_cierre_test.dart` y
`firebase emulators:exec --project demo-wallet-unsaac-s5-rules --only firestore 'npm --prefix rules-tests test'`
con las dependencias instaladas. Ver [cobertura](docs/cobertura.md), [rendimiento](docs/informe_rendimiento.md) y [seguridad](docs/seguridad.md).
Para revisar las correcciones tras la publicación, ejecutar `git fetch origin sesion-09-cierre` y `git switch --detach FETCH_HEAD` en una copia de revisión.

### Validación del cierre en Arch Linux

Análisis limpio (6,6 s). Se ejecutaron 340 pruebas Flutter en 3:16 con cobertura y concurrencia 1, incluidas las 332 anteriores y ocho nuevas. Se cubrieron 2 771 de 3 151 líneas (87,94 %). En el emulador Firestore pasaron los 12 casos originales y 11 nuevos, sin fallos. Se amplió el límite del benchmark a 300 s, se corrigió la confirmación de vaciado para explicar la restauración desde la papelera y se documentó el respaldo Android. El cotejo de Firebase se refiere a las reglas anteriores.

En Pixel_4 se ejecutó integration_test/app_test.dart con identidad simulada y repositorio en memoria. El controlador externo perdió conexión. Al repetir el flujo, el registro del proceso Android mostró éxito al recorrer acceso, Billetera y Panel en 16 s (+2 incluye el desmontaje). El AVD elevó automáticamente la memoria de 768 a 2560 MiB. Tras apagarlo se recompiló lib/main.dart en debug en 44,9 s sin claves REST privadas. Gradle advirtió que firebase_core aún aplica Kotlin Gradle Plugin. Evaluar su compatibilidad antes de actualizar Flutter.

Para instalar la compilación normal con el AVD ya iniciado usar `adb -s emulator-5554 install -r --no-streaming build/app/outputs/flutter-apk/app-debug.apk`. Verificar el serial con `adb devices` antes de instalar.

El APK normal se actualizó mediante ADB en Pixel_4. Se verificó pe.edu.unsaac.wallet_unsaac con fecha de instalación original del 05/12/2026 y actualización del 27/12/2026. ADB terminó sin dispositivos conectados. Esta comprobación de paquete no valida movimientos contra el servicio real.

### Inspección visual del autor en Pixel_4

El autor revisó Billetera y Panel y confirmó que se conservaron los saldos y los 11 movimientos financieros.

### Despliegue de R-03 y comprobación del Panel

El autor desplegó en producción las reglas corregidas de Firestore tras aprobar las 23 pruebas del emulador. Firebase CLI informó `Deploy complete!` y devolvió código 0. La copia obtenida de la consola coincidió con `firestore.rules` en contenido y SHA-256. El [informe de seguridad](docs/seguridad.md) detalla el cambio y su alcance.

Después del despliegue, el autor comprobó visualmente los saldos, los totales y los 11 movimientos del Panel sin errores de permisos visibles. La comprobación se limitó a visualizar los datos. No se hicieron escrituras ni se descartó el uso de la caché local.

## Sesión 10 · Taller · Empaquetado, firma y validación release

### Objetivo

Preparar Wallet UNSAAC para su distribución en Android mediante
versionado, firma digital propia, generación de artefactos release,
verificación de integridad y pruebas funcionales en un dispositivo físico.

### Entorno de trabajo

| Componente | Configuración |
| --- | --- |
| Sistema operativo | Arch Linux |
| Memoria RAM | 7,4 GiB |
| Flutter | 3.50.1 stable |
| Dart | 3.14.0 |
| Java | OpenJDK 17.0.21.1 |
| Dispositivo físico | Nubia Neo 3 GT 5G |
| Sistema móvil | Android 16, API 36 |
| Paquete Android | pe.edu.unsaac.wallet_unsaac |
| Rama base | sesion-09-cierre |
| Commit base | a65c27b5c901405ba2c05df0215a5f2974323c15 |

### Versionado

Se actualizó pubspec.yaml de 1.0.0+1 a 10.0.0+10.

- versionName: 10.0.0.
- versionCode: 10.
- minSdk: 24.
- targetSdk: 36.

### Firma digital y protección de credenciales

Se generó un almacén privado JKS con keytool, utilizando una clave
RSA de 2048 bits, certificado autofirmado SHA256withRSA, alias
wallet-unsaac y validez de 10000 días, hasta el 14/05/2054.

Se configuró android/app/build.gradle.kts para utilizar la firma
release en lugar de la firma debug.

Los archivos privados permanecen fuera del control de versiones:

- android/key.properties.
- android/keystore/wallet-unsaac.jks.

El directorio del keystore tiene permisos 700 y los archivos
privados tienen permisos 600.

Se proporciona android/key.properties.example como plantilla,
sin contraseñas reales. Cada desarrollador debe configurar
sus propias credenciales autorizadas.

Durante la configuración inicial se detectó un bloque plugins
duplicado en build.gradle.kts. Se corrigió y signingReport
finalizó correctamente en 24 segundos.

### Generación de artefactos

Comandos utilizados:

```bash
flutter build apk --release
flutter build appbundle --release
```

| Artefacto | Tamaño informado por Flutter | Tiempo Gradle |
| --- | ---: | ---: |
| app-release.apk | 57,7 MB | 273,1 s |
| app-release.aab | 58,2 MB | 8,6 s |

Rutas de salida:

- build/app/outputs/flutter-apk/app-release.apk
- build/app/outputs/bundle/release/app-release.aab

Las compilaciones finalizaron correctamente. Se conservó la
advertencia de compatibilidad futura de firebase_core con KGP.
No se actualizaron dependencias fuera del alcance del taller.

### Verificación de firma e integridad

Se verificó el APK mediante apksigner y el AAB mediante
jarsigner y keytool.

- APK: firma válida mediante APK Signature Scheme v2.
- AAB: jarsigner informó jar verified y código de salida 0.
- Ambos artefactos presentan el mismo certificado de firma.
- Las sumas SHA-256 de ambos archivos fueron verificadas.

El AAB presentó advertencias por certificado autofirmado,
ausencia de timestamp, atributos POSIX e inconsistencias
de lectura entre JarFile y JarInputStream. Se conservaron
los registros originales. La verificación local no acredita
por sí sola la aceptación del AAB en Google Play.

### Instalación en dispositivo físico

Se comprobó que la aplicación previamente instalada utilizaba
un certificado Android Debug diferente del certificado release.

El intento de actualización mediante adb install -r produjo
INSTALL_FAILED_UPDATE_INCOMPATIBLE, debido a la diferencia
entre las firmas.

Tras comprobar la existencia de los movimientos en Firestore,
se realizó una instalación limpia del APK release.

ADB informó Success y se verificaron versionName 10.0.0
y versionCode 10.

La aplicación presentó la pantalla de inicio de sesión.
Después de autenticarse se recuperaron los 11 movimientos
originales, con saldo de S/ 1083,90.

La recuperación de datos remotos no implica conservación
de todos los datos locales de la instalación anterior.

### Pruebas funcionales en release

| ID | Prueba | Resultado |
| --- | --- | --- |
| PF-01 | Autenticación y recuperación de movimientos | Aprobada |
| PF-02 | Registro de ingreso de S/ 10,00 | Aprobada |
| PF-03 | Edición del ingreso a S/ 20,00 | Aprobada |
| PF-04 | Eliminación lógica y papelera | Aprobada |
| PF-05 | Restauración y persistencia del movimiento | Aprobada |
| PF-06 | Filtros de ingresos y egresos | Aprobada |
| PF-07 | Ocultación de importes y gráficas por privacidad | Aprobada |
| PF-08 | Exportación del resumen CSV al portapapeles | Aprobada |

### Resultados financieros observados

| Operación | Movimientos activos | Saldo |
| --- | ---: | ---: |
| Recuperación inicial | 11 | S/ 1083,90 |
| Registro de ingreso | 12 | S/ 1093,90 |
| Edición del ingreso | 12 | S/ 1103,90 |
| Eliminación lógica | 11 | S/ 1083,90 |
| Restauración | 12 | S/ 1103,90 |
| Comprobación de persistencia | 12 | S/ 1103,90 |

El filtro de ingresos mostró nueve movimientos por S/ 1731,90.
El filtro de egresos mostró tres movimientos por S/ 628,00.

El resumen CSV presentó siete categorías cuya suma fue
S/ 2359,90, coincidente con el importe total del Panel.

Las categorías Otros y otros permanecen diferenciadas por
mayúsculas y minúsculas. No se modificó este comportamiento.

### Regresión automatizada

```bash
flutter analyze
flutter test --concurrency=1
git diff --check
```

| Indicador | Resultado |
| --- | --- |
| Pruebas base | 340/340 |
| Pruebas finales | 340/340 |
| Pruebas fallidas | 0 |
| Duración de pruebas finales | 1 min 57 s |
| Análisis estático final | Sin observaciones, 6,8 s |
| Pruebas funcionales release | 8/8 |
| Comprobación de diferencias Git | Sin errores |

### Evidencias y alcance

Se conservaron 30 capturas PNG y los registros técnicos
fuera del repositorio, en evidencias_sesion_10/taller.

No se publican contraseñas, keystores, registros privados
ni archivos de configuración de firma reales.

El taller acredita la generación y verificación local
de los artefactos release y la ejecución de las pruebas
funcionales descritas. No acredita una publicación efectiva
en Google Play ni una auditoría integral de seguridad.

La implementación se realizó manualmente por el estudiante,
con asistencia de ChatGPT para la orientación técnica,
los comandos, la configuración y la documentación,
sin utilizar Codex durante este taller.

### Sesión 10 · Reto 1 y complemento del taller

[Preparación para Play](docs/publicacion.md) y [lista E4](docs/checklist_publicacion.md).
La numeración se cotejó con las imágenes privadas. PF-01 corresponde a 16–17, PF-02 a 18,
PF-03 a 19, PF-04 a 20–21, PF-05 a 22–23, PF-06 a 24–25, PF-07 a 26 y PF-08 a 27–28.
El conjunto de 30 también incluye validación y publicación del taller en Git.
La intervención de Codex en los complementos se realizó después del taller original.

### Sesión 10 · Reto 2

[Android aislado](docs/ci.md) ejecuta análisis, suite secuencial y compilación temporal de validación. Consultar Actions por SHA para distinguir resultados del runner y registros locales.

### Sesión 10 · Reto 3

[Guía de variantes](docs/entornos.md). Usar `--flavor dev --dart-define=APP_ENV=dev` para ejemplos en memoria o `--flavor prod --dart-define=APP_ENV=prod` para el entorno conectado de Android. Los comandos de compilación de las secciones anteriores son históricos.

## Entrega E4 · Sesión 10 · Wallet UNSAAC

**Versión Android 10.0.0+10.** [Código del cierre](https://github.com/Timoteo369/wallet-unsaac/tree/sesion-10-cierre) · [Validación Android](https://github.com/Timoteo369/wallet-unsaac/actions/workflows/android.yml).

| Para preparar la entrega | Consultar |
|---|---|
| Usar la aplicación y practicar con datos de prueba | [Manual de usuario](docs/manual_usuario.md) |
| Explicar el diseño, firmar y comprobar la integridad | [Manual técnico y defensa](docs/manual_tecnico.md) |
| Seleccionar paquetes y reproducir compilaciones | [DEV y PROD](docs/entornos.md) · [CI](docs/ci.md) |
| Preparar publicación y privacidad | [Ficha de Play](docs/publicacion.md) · [Checklist](docs/checklist_publicacion.md) |
| Ensayar la demostración | [Guion de 4:20](docs/guion_video.md) · [Póster y QR](docs/poster.md) |

La carpeta privada contigua evidencias_sesion_10 conserva los registros del taller y las validaciones en directorios de cada reto. Para el AAB de distribución revisar el subdirectorio prod del intento final del reto 3. Los comandos actuales están en docs/entornos.md. El estudiante entregará el AAB al docente por un canal privado aprobado. No se dispone de enlace de pista interna. Las capturas de demostración con información ficticia y el enlace de grabación se incorporarán tras revisión personal.

Una diferencia de identificador evita que Android trate dos variantes como actualizaciones de la misma aplicación. El aislamiento también depende de seleccionar bien SDK y repositorios. La inspección de recursos y de código compilado reveló una referencia sobrante en DEV por lo que se reforzó la selección en compilación. Otra lección del taller es que validar la firma exige cotejar el certificado.

**Asistencia de IA.** Codex intervino después del taller para revisar el material, redactar la ficha, preparar gráficos desde recursos existentes, programar CI y flavors, añadir pruebas, compilar, auditar artefactos, generar el QR, preparar manuales y publicar las ramas autorizadas. El estudiante debe revisar los textos y el código, explicar personalmente sus decisiones, confirmar el respaldo y completar las evidencias visuales.

### Resultados de la entrega local

| Contraste | Evidencia comprobada |
|---|---|
| Suite Flutter | 348 pruebas sin fallos y [87,92 % de líneas cubiertas](docs/cobertura.md) en el cierre. Se mantienen las 340 del taller y ocho nuevas de configuración |
| Firestore | 23 aprobadas en proyecto demo, 0 fallidas. Sin cambios de producción |
| Distribución Android | APK DEV y PROD con ID y etiqueta separados. AAB PROD ofuscado y APK universal verificados con el certificado de distribución |
| Taller | Ocho comprobaciones del estudiante en release anteriores al cambio de variantes. Las 30 imágenes permanecen en privado |
| Integración continua | [Ejecución inicial](https://github.com/Timoteo369/wallet-unsaac/actions/runs/52621824178) con análisis y pruebas correctos y fallo de lint en Java 17. [Ejecución de variantes con Java 21](https://github.com/Timoteo369/wallet-unsaac/actions/runs/52624019389). Consultar el resultado final de cada SHA en Actions |
| Alcance | Pago y registro detenidos. Quedan las comprobaciones visuales en el teléfono, el respaldo externo, los formularios de Play y la entrega personal |

**Inventario privado reproducible.** Desde la raíz, el directorio `../evidencias_sesion_10/reto_3/validacion-final10` contiene `dev/app.apk`, `prod/app.apk`, `prod/prod.aab`, `prod/universal.apk` y `sha.log`. No compartir el árbol completo. Conservar símbolos fuera de la entrega ordinaria. Las rutas de taller y prevalidación designan compilaciones anteriores. Los PNG destinados a la ficha se encuentran en [docs/play](docs/play).
