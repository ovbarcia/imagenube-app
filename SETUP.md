# Configuración técnica

Guía rápida para dejar el proyecto funcionando (no es el marco teórico).

## 1. Crear proyecto en Supabase
1. Cuenta gratis en https://supabase.com (no pide tarjeta).
2. **New project** → nómbralo, elige región, espera a que aprovisione.

## 2. Crear el bucket de Storage
1. **Storage** → **New bucket** → nombre exacto: `imagenes`.
2. Marca **Public bucket** (necesario porque la app no tiene login).

## 3. Crear políticas RLS (Storage > Policies)
Sin esto, subir/descargar falla aunque el bucket sea público.
- **New policy → For full customization**
- Marca **SELECT** e **INSERT**, roles `anon` y `authenticated`
- Definición: `bucket_id = 'imagenes'`
- Guardar (repite para SELECT e INSERT si el panel las pide por separado)

## 4. Obtener URL y clave
1. **Project Settings > API Keys** → pestaña **"Legacy anon, service_role API keys"**.
2. Copia la **Project URL** y la clave **`anon`** (empieza con `eyJ...`).
   ⚠️ No uses la nueva "Publishable key" (`sb_publishable_...`): al día de
   hoy da error `"Invalid Compact JWS"` en Storage.
3. Pega ambas en `lib/main.dart`:
   ```dart
   await Supabase.initialize(
     url: 'https://TU-PROYECTO.supabase.co',
     anonKey: 'TU-ANON-KEY',
   );
   ```

## 5. Permisos

**Android** (`android/app/src/main/AndroidManifest.xml`, antes de `<application>`):
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>
```
Y en `<application ...>`: `android:requestLegacyExternalStorage="true"`

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSCameraUsageDescription</key><string>Necesita la cámara para tomar fotos</string>
<key>NSPhotoLibraryUsageDescription</key><string>Necesita acceso a tus fotos</string>
<key>NSPhotoLibraryAddUsageDescription</key><string>Necesita guardar imágenes en tu galería</string>
```

## 6. Correr
```bash
flutter pub get
flutter run
```

## Estructura
```
lib/
 ├─ main.dart                        # Inicializa Supabase
 ├─ screens/
 │   ├─ splash_screen.dart           # Pantalla de bienvenida
 │   └─ home_page.dart               # Pantalla principal (UI)
 └─ services/
     └─ cloud_storage_service.dart   # Subir/listar/descargar de la nube
```

**Nota Web:** las imágenes se manejan como bytes (`Uint8List` +
`Image.memory`), no como `File`/`Image.file`, porque estos últimos no
funcionan en Flutter Web.
