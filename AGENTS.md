# vcpkg-registry

Repositorio de registro privado para [`vcpkg`](https://vcpkg.io/). Contiene ports y triplets personalizados que se usan junto con una instalación estándar de vcpkg mediante `vcpkg-configuration.json`.

## Estructura

```
ports/           Ports modificados o personalizados
toolchains/      Configuración de compiladores para CMake
triplets/        Triplets personalizados para Linux, Windows, UWP y macOS
update_ports.sh  Actualización de ports desde una instalación local de vcpkg con Bash
update_ports.ps1 Actualización de ports desde una instalación local de vcpkg con PowerShell
```

## Ports del registro

Antes de actualizar un port, revisá sus diferencias con upstream. Este registro mantiene dos overlays.

### glog 0.7.1#3

- `visibility.patch` evita que glog fuerce visibilidad oculta en C, C++ y funciones inline. Se conserva PIC.
- Habilita pkg-config. En Windows ajusta las bibliotecas de `gflags` para las configuraciones Debug y Release y para el enlace estático. En el resto de plataformas declara `gflags` y, cuando se habilita `unwind`, `libunwind` en `Requires.private`.

### zlib 2.3.3

- El overlay manual compila zlib-ng. El port pasa directamente `-DZLIB_COMPAT=ON` a CMake para ofrecer la API de zlib. Se eliminó la asignación local redundante.
- Conservá los ajustes de pkg-config en Windows y de los archivos CMake en `lib/cmake/ZLIB`.

## Triplets

Los triplets viven en `triplets/` e incluyen configuraciones compartidas desde `triplets/configurations/`.

### Configuraciones base

La configuración común de Linux selecciona x64 y x86_64. Pasa PIC, la exportación de comandos de compilación y `ZLIB_COMPAT=ON` mediante `VCPKG_CMAKE_CONFIGURE_OPTIONS`. Ya no añade flags globales de compilación y enlace a todos los triplets Linux.

El triplet estático `x64-linux-clang` carga `toolchains/linux-clang.cmake` mediante una ruta relativa a `CMAKE_CURRENT_LIST_DIR`. Mantené esa ruta independiente del checkout. El toolchain incluye el de Linux de `$VCPKG_HOME` y configura Clang, las herramientas LLVM, LLD, PIC y la visibilidad predeterminada de símbolos. Verificá que la instalación externa esté disponible antes de configurar.

- `triplets/configurations/windows-configuration.cmake`
  - Fuerza `ZLIB_COMPAT=ON`.
  - Activa `CMAKE_EXPORT_COMPILE_COMMANDS`.

### Triplets disponibles

| Triplet | Plataforma | Enlace CRT | Enlace biblioteca | Notas |
|---------|------------|------------|-------------------|-------|
| `x64-linux` | Linux | dynamic | static | Base |
| `x64-linux-dynamic` | Linux | dynamic | dynamic | `VCPKG_FIXUP_ELF_RPATH=ON` |
| `x64-linux-release` | Linux | dynamic | static | Solo release |
| `x64-linux-clang` | Linux | dynamic | static | Compilador Clang |
| `x64-linux-clang-dynamic` | Linux | dynamic | dynamic | Clang + dynamic |
| `x64-linux-one-api` | Linux | dynamic | static | Intel oneAPI |
| `x64-linux-one-api-dynamic` | Linux | dynamic | dynamic | Intel oneAPI dynamic |
| `x64-windows-static-md` | Windows | dynamic | static | `/MD` con libs estáticas |
| `x64-windows-static-md-release` | Windows | dynamic | static | `/MD` + release only |
| `x64-windows-release` | Windows | dynamic | dynamic | Solo release |
| `x64-windows-static-release` | Windows | static | static | Solo Release |
| `x64-windows-clang` | Windows | dynamic | static | Ports con MSVC para aplicaciones compiladas con `clang-cl` |
| `x64-uwp` | UWP | dynamic | dynamic | |
| `x64-osx` | macOS | dynamic | static | |
| `x64-osx-dynamic` | macOS | dynamic | dynamic | |

## Overlays manuales

Algunos ports de este registro no son "forks con parches" de un upstream existente, sino overlays completos que reemplazan un port de vcpkg por otro. Estos ports se mantienen a mano y **no deben ser sobrescritos** por `update_ports.sh` / `update_ports.ps1`.

| Port | Reemplazo | Razón |
|------|-----------|-------|
| `zlib` | `madler/zlib` → `zlib-ng/zlib-ng` | Usar `zlib-ng` con `ZLIB_COMPAT=ON` para mejor rendimiento manteniendo compatibilidad con `zlib` |

La lista de overlays manuales está codificada en las variables `MANUAL_PORTS` (bash) y `$ManualPorts` (PowerShell) de los scripts de actualización. Si se añade otro reemplazo similar, actualizar ambos scripts y esta tabla.

## Actualización de ports

Los scripts `update_ports.sh` y `update_ports.ps1` refrescan los ports locales copiando los archivos desde el directorio `ports/` de una instalación local de vcpkg. Indica la ruta de esa instalación mediante `VCPKG_HOME` o, en PowerShell, con el parámetro `-VcpkgHome`.

Bash:
```bash
VCPKG_HOME=/ruta/a/vcpkg ./update_ports.sh
```

PowerShell:
```powershell
$env:VCPKG_HOME = "C:\ruta\a\vcpkg"
.\update_ports.ps1
```

**Comportamiento:**
- Los ports listados en `MANUAL_PORTS` / `$ManualPorts` se omiten y se reportan como overlays manuales.
- El resto se sobrescribe completamente con la versión del upstream local.
- El script Bash copia el contenido de cada port mediante `cp -a "$src_port"/. "$port_dir"/`; el sufijo `/.` evita crear una subcarpeta duplicada dentro del destino y conserva los archivos ocultos.
- Al finalizar se imprime un resumen: ports actualizados, manuales y locales que no existen en upstream.
- Si un port local no existe en upstream, se advierte para que decidas si quitarlo del registro.
- **No se escribe ningún archivo de log**; las decisiones relevantes se registran en este `AGENTS.md`.

**Modo reporte (sin copiar):**

Bash:
```bash
VCPKG_HOME=/ruta/a/vcpkg ./update_ports.sh --dry-run
```

PowerShell:
```powershell
$env:VCPKG_HOME = "C:\ruta\a\vcpkg"
.\update_ports.ps1 -ReportOnly
```

**Precaución:** después de correr el script, revisa siempre el diff final para confirmar que los cambios/forks documentados arriba siguen intactos.

## Convenciones

- Si se añade un nuevo port basado en upstream, documenta aquí la razón del fork y los archivos modificados.
- Mantener `ZLIB_COMPAT=ON` en cualquier triplet nuevo o configuración compartida.
- Preferir `-fPIC` y `-fvisibility=default` en builds no-Windows para mantener compatibilidad con consumidores dinámicos.
- **Siempre informar al usuario** qué cambios se hicieron en los ports después de ejecutar `update_ports.sh` / `update_ports.ps1`, incluso si el resultado fue "sin cambios". El resumen debe incluir: ports actualizados, overlays manuales omitidos, y cualquier port local que no exista en upstream.
- **Todo cambio en `staged` debe reflejarse en `AGENTS.md`**: si hay archivos en `staged` que correspondan a una decisión, modificación de port, nuevo triplet o cualquier cambio relevante, actualiza este archivo antes o junto con el commit. No es necesario documentar cambios que aún no estén en `staged`.

## Decisiones del proyecto

Las decisiones importantes se registran en este archivo, no en archivos de log efímeros.
**Solo se documentan decisiones reflejadas en `staged`**: si hay archivos en `staged` que representen una decisión importante, actualiza `AGENTS.md` para reflejar esos cambios antes de hacer commit. No documentes decisiones que aún no estén en `staged` ni formen parte del repositorio.

- El script original `update_ports.sh` exigía ejecutarse desde su propia carpeta y no copiaba archivos ocultos. Se corrigió para poder invocarse desde cualquier lugar y copiar todo el contenido de cada port con `cp -a "$src_port"/. "$port_dir"/`, evitando que el directorio fuente se anide dentro del destino.
- Se creó `update_ports.ps1` para poder ejecutar la actualización desde Windows sin depender de Git Bash.
- `zlib` es un **overlay manual**: reemplaza el port upstream `madler/zlib` por `zlib-ng/zlib-ng` con `ZLIB_COMPAT=ON`. Por eso está en la lista `MANUAL_PORTS` / `$ManualPorts` y no se actualiza automáticamente.
- Los scripts imprimen un resumen al finalizar y soportan modo reporte (`--dry-run` / `-ReportOnly`) para revisar qué harían sin modificar archivos.
- Las decisiones de agregar o eliminar ports del registro deben reflejarse actualizando esta guía (`AGENTS.md`) y, si aplica, la lista de overlays manuales en los scripts.

## Skill para agentes: actualización de ports

> Esta sección es una guía de comportamiento que los agentes podemos seguir cuando detectemos que los ports necesitan actualizarse. Puede ignorarse si el usuario da instrucciones explícitas de otro modo.

Si durante una tarea detectas que uno o más ports de este registro podrían necesitar actualización —por ejemplo, porque hay un nuevo upstream, fallos de build, advertencias de CVE, el problema que reporta el usuario podría solucionarse actualizando los ports, se detectan cambios en los ports, o el usuario lo solicita—, **pregunta al usuario antes de ejecutar `update_ports.sh` o `update_ports.ps1`**.

Sigue este orden:

1. **Informa al usuario** qué port(s) quieres actualizar y por qué.
2. **Pregunta si quiere proseguir** con la actualización.
3. Si acepta, **verifica** que `VCPKG_HOME` apunta a una instalación local de vcpkg.
4. **Ejecuta** el script correspondiente y revisa el diff resultante para asegurarte de que los cambios/forks documentados se mantienen.
5. **Reporta** el resumen: ports actualizados, overlays manuales omitidos, y ports locales que no existan en upstream.

No ejecutes la actualización automáticamente sin confirmación.
