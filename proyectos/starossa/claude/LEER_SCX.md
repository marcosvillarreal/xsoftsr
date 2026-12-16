# Cómo leer y editar formularios VFP (.scx / .vcx)

Armado el 15/12/2026 con el método de `E:\GitHub\xsoftai\Proyectos\GMSmart\mimemoria.md`, `GMSmart\migracion-vfp-web.md` y las memorias de distribuidora (`xsoftsql\Proyectos\distribuidora` y `xsoftsql\Desarrollo\forms`).

## Leer (solo lectura)

Un `.scx` es una tabla DBF y su memo es el `.sct`; un `.vcx` es igual, con `.vct`. Tienen que estar los dos archivos en la misma carpeta.

`dump_scx.ps1` (copia idéntica del de `GMSmart\migracion-vfp\parser`) lo vuelca a JSON con `VFPOLEDB.1`. Ese proveedor es solo de 32 bits: hay que usar el PowerShell de `SysWOW64`.

```powershell
& "$env:WINDIR\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "E:\GitHub\xsoftsr\proyectos\starossa\claude\dump_scx.ps1" -Folder "E:\GitHub\xsoftsr\proyectos\starossa\FORMS\venta" -FileName "regfacvtapub.scx" -OutJson "$env:TEMP\regfacvtapub.json"
```

| Parámetro | Valor |
|---|---|
| `-Folder` | Carpeta del formulario |
| `-FileName` | Nombre con extensión (sin ella busca un `.dbf`) |
| `-OutJson` | Archivo de salida, fuera del repo |

Conexión que usa: `Provider=VFPOLEDB.1;Data Source=<carpeta>;Collating Sequence=machine;`, cursor estático (`CursorType = 3`).

### Campos útiles del JSON
- `objname`, `baseclass`, `class`: nombre y tipo del objeto.
- `parent`: ruta completa del padre, con puntos. Con eso se arma el árbol.
- `classloc`: `.vcx` de la clase; vacío si es nativa de VFP.
- `properties`: solo lo que el objeto cambia respecto de su clase. Lo heredado se busca en el `.vcx`.
- `methods`: código fuente. `objcode` es el compilado y se ignora.
- `reserved3`: propiedades y métodos agregados al formulario.

## Editar

1. Partir siempre de la versión instalada y comparar fecha y hash: Marcos también edita los formularios. Tienen que estar cerrados en VFP.
2. Respaldar `.scx` y `.sct` en la misma carpeta del formulario, en `respaldo_AAAAMMDD_<cambio>`, y verificar el MD5.
3. Trabajar en una copia fuera del repo: FoxBin2Prg (`.scx` a `.sc2`), editar el `.sc2`, regenerar el `.scx` y `COMPILE FORM`.
4. Comparar el texto para confirmar que cambió solo lo previsto, y recién ahí instalar.

- **VFP:** `C:\Program Files (x86)\Microsoft Visual FoxPro 9\vfp9.exe -t script.prg`, en segundo plano.
- **FoxBin2Prg:** `E:\GitHub\xsoftsql\Desarrollo\Herramientas\foxbin2prg`, o el `foxbin2prg-1.21.03.zip` de `xsoftsql\Desarrollo` extraído fuera del repo. `xsoftsql\Desarrollo\foxbin2prg` se anotó como incompleta el 28/10/2026.

### Reglas
- Nunca editar un `.sct` como texto: se rompe el encabezado del memo (error 41).
- El `.sc2` está en cp1252: respetar la codificación.
- Un `.sc2` ya existente puede no coincidir con el formulario: vale lo que diga el `.scx`.
- Toda propiedad o método que se agregue se declara en `reserved3` (propiedad: `nombre descripcion`; método: `*nombre descripcion`).
- Para saber si existe una propiedad, `PEMSTATUS(objeto, 'nombre', 5)`.
- Controlar siempre lo que devuelve `CrearCursorAdapter`.
- Después de un `SELECT` de un solo registro, `GO TOP` antes de leer campos.
- No usar `&&` dentro de un texto en un `.prg`: corta la línea.
- `DO archivo.prg` deja un `.FXP` al lado: no correr scripts desde carpetas del repo.
- Clases compartidas (`.vcx`): no se compilan ni se instalan. Se entrega un `.prg` con los métodos y Marcos los pasa a mano.
