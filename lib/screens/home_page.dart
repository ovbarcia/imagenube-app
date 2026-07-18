// ============================================================
// home_page.dart
// ------------------------------------------------------------
// Pantalla principal de la app. Contiene la interfaz de usuario
// (UI) y conecta las acciones del usuario con:
//   - image_picker: para elegir/tomar una foto en el dispositivo.
//   - CloudStorageService: para subir/descargar esa foto a la nube.
//   - gal: para guardar la imagen descargada en la Galería real del
//     sistema (visible en la app de Fotos/Galería del teléfono).
//
// NOTAS TÉCNICAS IMPORTANTES:
//
// 1) Esta pantalla trabaja con los BYTES de la imagen (Uint8List) y
//    los muestra con Image.memory(), en vez de usar la clase File de
//    dart:io con Image.file(). Esto es a propósito: Image.file() NO
//    funciona en Flutter Web, porque el navegador no expone rutas de
//    disco como lo hace un celular. Trabajando con bytes, el mismo
//    código funciona igual en Web, Android, iOS y escritorio.
//
// 2) Para "descargar" una imagen de forma que SÍ aparezca en la
//    Galería del teléfono, no basta con guardar el archivo en la
//    carpeta privada de la app (getApplicationDocumentsDirectory);
//    esa carpeta no es visible para la app de Galería. Por eso se usa
//    el paquete `gal`, que guarda directamente en el almacenamiento
//    de medios público del sistema (MediaStore en Android / Photos
//    en iOS).
//
// Flujo típico que cumple con la actividad:
//   1. El usuario selecciona o toma una foto desde el dispositivo.
//   2. La foto se muestra en pantalla (preview) usando sus bytes.
//   3. El usuario presiona "Subir a la nube" -> se sube con Supabase
//      Storage y queda disponible en la lista de imágenes en la nube.
//   4. El usuario puede ver la lista de imágenes de la nube y
//      presionar "Descargar" para traer cualquiera de vuelta,
//      mostrarla, y (fuera de la Web) guardarla en la Galería del
//      dispositivo.
// ============================================================

import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/cloud_storage_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Objeto de la librería image_picker que abre la cámara o la galería.
  final ImagePicker _selectorImagen = ImagePicker();

  // Nuestro servicio propio que habla con Supabase Storage.
  final CloudStorageService _servicioNube = CloudStorageService();

  // Bytes de la imagen actualmente seleccionada/tomada/descargada.
  // Se usan bytes (en vez de un File) para que la preview funcione
  // igual en Web y en dispositivos móviles.
  Uint8List? _imagenBytes;

  // Nombre original del archivo (se usa al subirlo, para conservar
  // la extensión .jpg/.png, etc.).
  String? _imagenNombre;

  // Controla si se está subiendo (para mostrar un loading / progreso).
  bool _subiendo = false;
  double _progresoSubida = 0.0;

  // Lista de imágenes que ya existen en la nube.
  List<FileObject> _imagenesEnNube = [];
  bool _cargandoLista = false;

  @override
  void initState() {
    super.initState();
    // Al abrir la app, cargamos de una vez la lista de imágenes
    // que ya están en la nube.
    _actualizarListaNube();
  }

  // ----------------------------------------------------------
  // AVISOS (SNACKBARS) CON UN ESTILO MÁS CUIDADO
  // ----------------------------------------------------------

  /// Muestra un aviso corto y flotante en la parte inferior, con
  /// bordes redondeados y color según el tipo de mensaje, en vez del
  /// SnackBar plano y negro por defecto de Flutter.
  void _mostrarAviso(
    String mensaje, {
    bool esError = false,
    IconData icono = Icons.check_circle_outline,
  }) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final colorFondo = esError ? theme.colorScheme.error : Colors.indigo;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colorFondo,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Icon(
                esError ? Icons.error_outline : icono,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mensaje,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // ----------------------------------------------------------
  // 1) SELECCIONAR / TOMAR UNA FOTO
  // ----------------------------------------------------------

  /// Abre la galería del dispositivo para que el usuario elija una foto.
  Future<void> _elegirDeGaleria() async {
    final XFile? archivo = await _selectorImagen.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80, // comprime un poco la imagen (0-100)
    );
    await _cargarArchivoSeleccionado(archivo);
  }

  /// Abre la cámara del dispositivo para tomar una foto nueva.
  Future<void> _tomarFoto() async {
    final XFile? archivo = await _selectorImagen.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    await _cargarArchivoSeleccionado(archivo);
  }

  /// Lee los bytes del archivo elegido/tomado y los guarda en el estado.
  /// readAsBytes() funciona igual en Web, Android, iOS y escritorio,
  /// a diferencia de convertirlo a un File de dart:io.
  Future<void> _cargarArchivoSeleccionado(XFile? archivo) async {
    if (archivo == null) return;
    final bytes = await archivo.readAsBytes();
    setState(() {
      _imagenBytes = bytes;
      _imagenNombre = archivo.name;
    });
  }

  // ----------------------------------------------------------
  // 2) SUBIR (CARGAR) LA IMAGEN A LA NUBE
  // ----------------------------------------------------------

  Future<void> _subirImagenActual() async {
    if (_imagenBytes == null) return;

    setState(() {
      _subiendo = true;
      _progresoSubida = 0.0;
    });

    try {
      // Llamamos al servicio, que hace todo el trabajo con Supabase.
      await _servicioNube.subirImagen(
        _imagenBytes!,
        _imagenNombre ?? 'imagen.jpg',
      );

      setState(() => _progresoSubida = 1.0);

      _mostrarAviso('Imagen subida a la nube', icono: Icons.cloud_done);

      // Refrescamos la lista para que aparezca la nueva imagen subida.
      await _actualizarListaNube();
    } catch (error) {
      _mostrarAviso('Error al subir la imagen', esError: true);
    } finally {
      if (mounted) {
        setState(() {
          _subiendo = false;
        });
      }
    }
  }

  // ----------------------------------------------------------
  // 3) LISTAR Y DESCARGAR IMÁGENES DE LA NUBE
  // ----------------------------------------------------------

  Future<void> _actualizarListaNube() async {
    setState(() => _cargandoLista = true);
    try {
      final lista = await _servicioNube.listarImagenes();
      setState(() => _imagenesEnNube = lista);
    } catch (error) {
      _mostrarAviso('Error al listar imágenes de la nube', esError: true);
    } finally {
      if (mounted) setState(() => _cargandoLista = false);
    }
  }

  Future<void> _descargarImagen(FileObject archivo) async {
    try {
      final bytes = await _servicioNube.descargarImagenBytes(archivo.name);

      setState(() {
        _imagenBytes = bytes;
        _imagenNombre = archivo.name;
      });

      if (kIsWeb) {
        // En la Web no se puede escribir en la Galería del sistema por
        // restricciones del navegador; solo mostramos la vista previa.
        _mostrarAviso('Imagen descargada y mostrada arriba');
        return;
      }

      // Fuera de la Web: guardamos la imagen en la Galería/Fotos real
      // del dispositivo (no en la carpeta privada de la app), usando
      // el paquete `gal`. Este paquete pide el permiso necesario por
      // su cuenta la primera vez.
      await Gal.putImageBytes(bytes, name: archivo.name);

      _mostrarAviso('Imagen guardada en tu galería', icono: Icons.image);
    } on GalException catch (_) {
      // Ocurre, por ejemplo, si el usuario niega el permiso de acceso
      // a fotos/galería.
      _mostrarAviso(
        'No se pudo guardar en la galería (revisa permisos)',
        esError: true,
      );
    } catch (error) {
      _mostrarAviso('Error al descargar la imagen', esError: true);
    }
  }

  // ----------------------------------------------------------
  // INTERFAZ (UI)
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Imágenes: Local y Nube'),
      ),
      body: RefreshIndicator(
        onRefresh: _actualizarListaNube,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- Vista previa de la imagen seleccionada ----
            _buildPreview(),
            const SizedBox(height: 16),

            // ---- Botones para elegir la imagen ----
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _elegirDeGaleria,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _tomarFoto,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Cámara'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---- Botón para subir la imagen elegida a la nube ----
            ElevatedButton.icon(
              onPressed: (_imagenBytes != null && !_subiendo)
                  ? _subirImagenActual
                  : null,
              icon: const Icon(Icons.cloud_upload),
              label: Text(
                _subiendo
                    ? 'Subiendo... ${(100 * _progresoSubida).toStringAsFixed(0)}%'
                    : 'Subir a la nube',
              ),
            ),
            if (_subiendo) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: _progresoSubida),
            ],

            const Divider(height: 32),

            // ---- Lista de imágenes ya guardadas en la nube ----
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Imágenes en la nube',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                IconButton(
                  onPressed: _actualizarListaNube,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (_cargandoLista) const LinearProgressIndicator(),
            if (!_cargandoLista && _imagenesEnNube.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Todavía no hay imágenes en la nube.'),
              ),
            ..._imagenesEnNube.map(
              (archivo) => Card(
                child: ListTile(
                  leading: const Icon(Icons.image),
                  title: Text(
                    archivo.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: () => _descargarImagen(archivo),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Muestra la imagen seleccionada/tomada/descargada, o un espacio
  /// vacío con un ícono si todavía no hay ninguna.
  /// Usa Image.memory() (bytes) en vez de Image.file(), porque
  /// Image.file() no está soportado en Flutter Web.
  Widget _buildPreview() {
    if (_imagenBytes == null) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Icon(Icons.image_outlined, size: 64, color: Colors.grey),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(
        _imagenBytes!,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}