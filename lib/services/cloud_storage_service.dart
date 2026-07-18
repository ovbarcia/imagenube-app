// ============================================================
// cloud_storage_service.dart
// ------------------------------------------------------------
// Este archivo concentra TODA la lógica relacionada con la nube
// (Supabase Storage). Separarlo del código de la interfaz (UI)
// es una buena práctica: si mañana el equipo decide cambiar de
// proveedor de nube, solo se tendría que modificar este archivo,
// sin tocar las pantallas de la app.
//
// Se usa Supabase Storage porque su plan gratuito NO exige tarjeta
// de crédito: alcanza con crear una cuenta y un proyecto en
// https://supabase.com
//
// IMPORTANTE: este servicio trabaja con bytes (Uint8List) en vez de
// con la clase File de dart:io. Esto es a propósito: File/Image.file
// NO funcionan en Flutter Web (el navegador no expone rutas de disco
// como un celular), así que usando bytes el mismo código sirve para
// Web, Android, iOS y escritorio sin necesitar casos especiales.
//
// Funcionalidades que ofrece:
//   1. subirImagen()            -> Carga (upload) una imagen a la nube.
//   2. listarImagenes()         -> Obtiene la lista de imágenes ya subidas.
//   3. descargarImagenBytes()   -> Descarga (download) los bytes de una
//                                  imagen desde la nube.
// ============================================================

import 'dart:typed_data';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

class CloudStorageService {
  // Cliente de Supabase ya inicializado en main.dart.
  final SupabaseClient _supabase = Supabase.instance.client;

  // Nombre del "bucket" (la carpeta/contenedor) de Supabase Storage
  // donde se guardan las imágenes. Este bucket se debe crear una vez
  // desde el panel de Supabase (ver SETUP.md).
  static const String _bucket = 'imagenes';

  /// Sube los bytes de una imagen ([bytes]) a Supabase Storage y
  /// devuelve la URL pública para verla o descargarla.
  /// [nombreOriginal] se usa solo para conservar la extensión del
  /// archivo (.jpg, .png, etc.) en el nombre final.
  Future<String> subirImagen(
    Uint8List bytes,
    String nombreOriginal,
  ) async {
    // Se genera un nombre único usando la fecha/hora actual para evitar
    // que dos imágenes distintas se sobrescriban entre sí en la nube.
    final nombreArchivo =
        '${DateTime.now().millisecondsSinceEpoch}_${path.basename(nombreOriginal)}';

    // uploadBinary() sube directamente los bytes al bucket indicado.
    // (Se usa uploadBinary en vez de upload() porque upload() espera un
    // File de dart:io, que no existe/funciona en Flutter Web).
    await _supabase.storage.from(_bucket).uploadBinary(
          nombreArchivo,
          bytes,
          fileOptions: const FileOptions(
            cacheControl: '3600',
            upsert: false,
          ),
        );

    // getPublicUrl() arma la URL pública con la que luego se puede
    // descargar o mostrar la imagen (por ejemplo, con Image.network).
    // Esto requiere que el bucket esté configurado como público
    // (ver SETUP.md).
    return _supabase.storage.from(_bucket).getPublicUrl(nombreArchivo);
  }

  /// Devuelve la lista de archivos (nombre y metadatos) que existen
  /// actualmente en el bucket de la nube.
  Future<List<FileObject>> listarImagenes() async {
    final List<FileObject> archivos =
        await _supabase.storage.from(_bucket).list();

    // Ordenamos del más nuevo al más viejo usando la fecha de creación.
    archivos.sort((a, b) {
      final fechaA = a.createdAt ?? '';
      final fechaB = b.createdAt ?? '';
      return fechaB.compareTo(fechaA);
    });

    return archivos;
  }

  /// Descarga los bytes de una imagen de la nube (dado su
  /// [nombreArchivo] dentro del bucket). Devuelve los bytes listos
  /// para mostrarse con Image.memory() o guardarse en un archivo local.
  Future<Uint8List> descargarImagenBytes(String nombreArchivo) async {
    return await _supabase.storage.from(_bucket).download(nombreArchivo);
  }

  /// (Opcional / extra) Elimina una imagen de la nube.
  /// Útil si se quiere agregar la opción de "borrar" en la app.
  Future<void> eliminarImagen(String nombreArchivo) async {
    await _supabase.storage.from(_bucket).remove([nombreArchivo]);
  }
}