# Tutorial de Blood: de cero a tu primer programa

Por **Alan Enríquez** · diciembre de 2026

## Qué es Blood

Blood es un lenguaje de programación de sistemas creado por Anomaly, el equipo detrás de OpenCode. Compila a código nativo y a WebAssembly. La versión 0.0.19, publicada el 22 de diciembre de 2026, fue su primera versión pública; este tutorial se probó con la 0.0.19 y se corrió en WSL con la 0.0.20.

Es **pre-alpha**: la sintaxis y la librería estándar van a cambiar y no hay compatibilidad hacia atrás antes de la 1.0. Sirve para aprender y experimentar, no para producción. Su criptografía y su TLS no están auditadas.

| Característica | Qué significa en la práctica |
| --- | --- |
| Sin recolector de basura | La memoria se libera sola al terminar de usarse; el compilador revisa quién es dueño de cada valor |
| Sin `unsafe` en tu código | Un programa normal no puede corromper memoria |
| Efectos explícitos (`needs`) | Cada función dice qué servicios usa: consola, archivos, reloj, red |
| Errores explícitos (`fails`) | Cada función dice qué errores puede lanzar |
| Refinement types | Tipos con una condición, como “un número mayor a 0” |
| Pruebas integradas | `test` y `assert` viven en el mismo archivo que el código |
| Revisión incremental | `blood check` y `blood test` solo revisan lo que cambió |

La idea central: el compilador sabe qué hace cada función con el mundo exterior. Por eso puedes cambiar la consola o el disco por versiones falsas en una prueba, sin librerías de mocks.

- Repositorio: [github.com/anomalyco/blood](https://github.com/anomalyco/blood)
- Notas de la versión: [v0.0.19](https://github.com/anomalyco/blood/blob/main/releases/v0.0.19.md)

## Instalación en Windows (WSL + Ubuntu 24.04)

Blood no tiene instalador para Windows todavía (es experimental y hay que compilarlo uno mismo). La ruta fácil es WSL2 con Ubuntu 24.04, que trae Clang 18; Blood pide Clang 16 o más nuevo.

| Sistema | Requisitos |
| --- | --- |
| Linux x86-64 (WSL) | glibc 2.27+, Clang 16+, CPU Intel Haswell / AMD Zen o más nueva (AVX2) |
| Linux arm64 | glibc 2.27+, Clang 16+ |
| macOS 15+ Apple Silicon | Xcode Command Line Tools |
| Windows nativo | Experimental, hay que compilarlo |

1. En PowerShell: `wsl --install -d Ubuntu-24.04` y reinicia.
2. En Ubuntu: `sudo apt update && sudo apt install -y clang curl`
3. Revisa tu CPU: `grep -o -m1 avx2 /proc/cpuinfo` debe imprimir `avx2`. Si no, usa `BLOOD_CPU=generic`.
4. Instala Blood:

```sh
cd ~
curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh
sh install.sh
```

5. Agrega Blood al PATH según tu shell:

| Shell | Comando |
| --- | --- |
| fish | `fish_add_path ~/.blood/bin` |
| bash | `echo 'export PATH="$HOME/.blood/bin:$PATH"' >> ~/.bashrc` y luego `source ~/.bashrc` |
| zsh | igual que bash, con `~/.zshrc` |

6. Comprueba: `blood --version`. Para actualizar después: `blood update`.

### Tu primer proyecto

```sh
blood new hola
cd hola
blood run
```

`blood new` crea esta estructura:

| Archivo | Para qué sirve |
| --- | --- |
| `package.blood` | Nombre, versión y función de entrada (`entry: "hola.main"`) |
| `main.blood` | Tu código |
| `.gitignore` | Ya ignora `.blood/`, la carpeta de compilación |
| `AGENTS.md` | Instrucciones para agentes de IA que trabajen en el proyecto |

El `main.blood` que genera:

```rust
namespace hola

pub fn greet() -> str {
    "hello from hola\n"
}

pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(greet())?
}

test "greets" {
    assert greet() == "hello from hola\n"
}
```

Blood compila **proyectos**, no archivos sueltos: `blood run` busca `package.blood` en la carpeta actual. Trabaja dentro de `~` en Linux y no en `/mnt/c/...`, porque compila mucho más rápido.

## Lo básico del lenguaje

Si conoces Python o JavaScript, Blood se parece más a Rust: tipos explícitos, llaves y la última expresión como valor de regreso. Todo el código de este tutorial se compiló y probó con Blood 0.0.19.

### Reglas de escritura

| Regla | Ejemplo |
| --- | --- |
| Sin punto y coma al final | `let x: u64 = 5` |
| Comentarios solo con `//` (no existe `/* */`) | `// esto es un comentario` |
| Rutas con punto, nunca `::` | `std.sys.Stdio.write_out(...)` |
| Sin `import`: escribes la ruta completa | `std.num.parse_u64(texto)` |
| Cada archivo empieza con su `namespace` | `namespace tanda` |
| `let` ya es mutable (no existe `let mut`) | `let total: u64 = 0` y luego `total = total + 1` |
| `pub` hace visible algo fuera del paquete | `pub fn main()` |

### Tipos más usados

| Tipo | Qué guarda |
| --- | --- |
| `u8`, `u16`, `u32`, `u64` | Enteros sin signo (0 o más) |
| `i8` … `i64` | Enteros con signo |
| `f32`, `f64` | Decimales |
| `bool` | `true` o `false` |
| `str` | Texto |
| `Vec<T>` | Lista que crece |
| `Option<T>` | Un valor que puede no existir |

Los números sueltos necesitan tipo: `let x = 5` no compila (`untyped_literal`), pero `let x: u64 = 5` sí. El texto no lo necesita: `let nombre = "Alan"` funciona.

### Funciones

El tipo de regreso va después de `->`. La última línea, sin punto y coma, es lo que regresa.

```rust
pub fn doble(n: u64) -> u64 {
    n * 2
}
```

### Condiciones

`if` también es una expresión: puede regresar un valor.

```rust
pub fn clasificar(edad: u64) -> str {
    if edad >= 18 { "adulto" } else { "menor" }
}
```

### Ciclos

```rust
pub fn suma_hasta(n: u64) -> u64 {
    let total: u64 = 0
    for i in 1..=n {          // 1..=n incluye n; 0..n no lo incluye
        total = total + i
    }
    total
}

pub fn cuenta_regresiva(desde: u64) -> u64 {
    let n: u64 = desde
    let pasos: u64 = 0
    while n > 0 {
        n = n - 1
        pasos = pasos + 1
    }
    pasos
}
```

### match

`match` revisa un valor contra varios casos. Tiene que cubrirlos todos; `_` atrapa el resto.

```rust
pub fn dia(n: u64) -> str {
    match n {
        1 => "lunes",
        2 => "martes",
        _ => "otro",
    }
}
```

### Texto con variables

`$nombre` mete una variable en el texto. Para algo más largo usa `${...}`. Para escribir un signo de pesos literal usa `$$`.

```rust
pub fn saludo(nombre: str, edad: u64) -> str {
    "Hola $nombre, tienes $edad años y cuestas $$0"
}
// saludo("Ana", 3) == "Hola Ana, tienes 3 años y cuestas $0"
```

Ojo: `"$user.name"` imprime `user` y luego el texto `.name`. Para campos escribe `"${user.name}"`.

### Listas (Vec)

```rust
let v: Vec<u64> = Vec.new()
v.push(10)
v.push(20)
let total: u64 = 0
for x in v {
    total = total + x
}
// v.len() == 2, total == 30
```

### Imprimir en consola

Imprimir es un efecto: `main` declara que usa la consola (`needs`) y que escribir puede fallar (`fails`). El `?` pasa ese posible error hacia arriba.

```rust
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let nombre = "Alan"
    std.sys.Stdio.write_out("${saludo(nombre, 30)}\n")?
    std.sys.Stdio.write_out("doble de 21 = ${doble(21)}\n")?
}
```

Salida:

```text
Hola Alan, tienes 30 años y cuestas $0
doble de 21 = 42
```

## Structs, enums y Option

Un `struct` agrupa datos; un `enum` dice “es una de estas opciones”; `Option` dice “puede haber valor o no”.

### Struct y métodos

Los campos pueden tener valor por defecto. Un método es una función `Tipo.nombre` cuyo primer parámetro es ese tipo.

```rust
pub struct Socio { nombre: str, numero: u64, aportacion: u64 = 1000 }

pub fn Socio.bolsa(s: Socio, personas: u64) -> u64 {
    s.aportacion * personas
}

let s = Socio { nombre: "Ana", numero: 3 }     // aportacion toma 1000
s.bolsa(10)                                    // 10000
let t = Socio { aportacion: 500, ..s }         // copia el resto de s
t.bolsa(10)                                    // 5000
```

### Enum y match

Cada variante puede llevar datos. `@derive(Copy, Eq)` le pide al compilador que genere copia y comparación.

```rust
@derive(Copy, Eq)
pub enum Estado { Pendiente, Pagado { semana: u64 }, Atrasado(u64) }

pub fn describir(e: Estado) -> str {
    match e {
        .Pendiente => "pendiente",
        .Pagado { semana } => "pagó en la semana $semana",
        .Atrasado(dias) => "atrasado $dias días",
    }
}

describir(Estado.Pagado { semana: 4 })   // "pagó en la semana 4"
describir(.Atrasado(2))                  // "atrasado 2 días"
```

Cuando el tipo ya se sabe, basta con `.Atrasado(2)`; si no, escribe `Estado.Atrasado(2)`.

### Option

`Option<T>` es `.Some(valor)` o `.None`. Blood no tiene `null`.

```rust
pub fn buscar(numeros: Vec<u64>, buscado: u64) -> Option<u64> {
    for i in 0..numeros.len() {
        if numeros[i] == buscado { return .Some(i) }
    }
    .None
}

if buscar(v, 9) is .Some(pos) {
    // aquí pos ya es un u64
}
```

`x is .Some(v)` revisa y saca el valor en un solo paso. Ojo: escribe `.Some(x)`, no `Some(x)`; sin el punto da error (`unbound_name`).

### Dueños y préstamos (lo mínimo)

Blood no tiene recolector de basura: cada valor tiene un dueño y se libera cuando el dueño termina. Por defecto una función solo **lee** lo que recibe.

| Parámetro | Significa |
| --- | --- |
| `x: T` | Lo lee prestado; no lo puede cambiar |
| `mut x: T` | Lo puede cambiar (en la llamada también escribes `mut`) |
| `move x: T` | Se queda con él; el que llamó ya no lo puede usar |

Si necesitas una copia, usa `.clone()`.

## Errores: fails, ?, ?? y try/catch

En Blood una función que puede fallar lo declara en su firma con `fails { ... }`. No hay excepciones escondidas: si no está en `fails`, esa función no puede fallar con ese error.

### Definir y lanzar un error

```rust
pub enum ErrorTanda { SinPersonas, MontoInvalido { monto: u64 } }

pub fn validar(personas: u64, monto: u64) -> u64 fails { ErrorTanda } {
    if personas == 0 { fail ErrorTanda.SinPersonas }
    if monto == 0 { fail ErrorTanda.MontoInvalido { monto: monto } }
    personas * monto
}
```

### Tres formas de manejarlo

| Operador | Qué hace | Cuándo usarlo |
| --- | --- | --- |
| `?` | Si falla, pasa el error a quien te llamó | Tu función también declara ese `fails` |
| `??` | Si falla, usa un valor por defecto | Un error no importa y tienes un valor de respaldo |
| `try { } catch { }` | Decide qué hacer con cada error | Cada error necesita una respuesta distinta |

```rust
// ?  pasa el error hacia arriba
pub fn bolsa_doble(personas: u64, monto: u64) -> u64 fails { ErrorTanda } {
    let b: u64 = validar(personas, monto)?
    b * 2
}

// ??  valor por defecto
pub fn bolsa_o_cero(personas: u64, monto: u64) -> u64 {
    validar(personas, monto) ?? 0
}

// try/catch  una respuesta por error
pub fn mensaje(personas: u64, monto: u64) -> str {
    try {
        let b: u64 = validar(personas, monto)?
        "bolsa de $b"
    } catch {
        ErrorTanda.SinPersonas => "no hay personas",
        ErrorTanda.MontoInvalido { .. } => "monto inválido",
    }
}
```

| Llamada | Resultado |
| --- | --- |
| `mensaje(10, 1000)` | `"bolsa de 10000"` |
| `mensaje(0, 1000)` | `"no hay personas"` |
| `mensaje(10, 0)` | `"monto inválido"` |
| `bolsa_o_cero(0, 1000)` | `0` |

### Traps: cuando el programa se detiene

Algunos errores no se declaran; detienen el programa (un *trap*). Ejemplo: restar `3 - 5` en un `u64` da `blood trap: integer_overflow`. Las sumas, restas y multiplicaciones se revisan, igual que dividir entre cero y salirse de una lista (`bounds_check`). Un programa compilado sale con código 101 en un trap y con 1 en un error que nadie atrapó.

## Efectos: service, layer y provide

Esta es la parte que hace distinto a Blood. Tu lógica dice **qué** necesita (un service); otra pieza dice **cómo** se hace (una layer); y `main` o una prueba eligen **cuál** usar (con `provide`).

| Pieza | Qué es | Analogía |
| --- | --- | --- |
| `service` | Lista de operaciones, sin código | El contrato: “necesito alguien que envíe mensajes” |
| `layer` | Una implementación de ese service | Quien lo cumple: WhatsApp, consola, o nadie |
| `needs { S }` | La función declara que usa S | “Esta función manda mensajes” |
| `provide { L } { ... }` | Elige la layer para ese bloque | “Aquí los mensajes van por consola” |

### Ejemplo paso a paso

```rust
// 1. El service solo dice QUÉ se puede hacer.
service Mensajero {
    fn enviar(texto: str)
}

// 2. Cada layer dice CÓMO se hace.
layer MensajeroConsola: Mensajero needs { std.sys.Stdio } {
    fn enviar(texto: str) {
        std.sys.Stdio.write_out("$texto\n") ?? ()
    }
}

layer MensajeroMudo: Mensajero {
    fn enviar(texto: str) { }
}

// 3. La lógica solo pide el service. No sabe si es consola o nada.
fn avisar_turno(numero: u64) needs { Mensajero } {
    Mensajero.enviar("Te toca cobrar, numero $numero")
}

// 4. main elige la layer con provide.
pub fn main() needs { std.sys.Stdio } {
    provide { MensajeroConsola } {
        avisar_turno(3)
    }
}
```

Salida: `Te toca cobrar, numero 3`.

`MensajeroConsola` usa la consola, así que `main` necesita `needs { std.sys.Stdio }`. Si lo quitas, el compilador lo rechaza con `missing_provider` y te dice qué agregar.

### Probar sin tocar la consola real

La librería estándar trae layers para pruebas. `std.sys.Stdio.Capture` guarda en memoria lo que se imprime para que lo revises:

```rust
test "el aviso dice el numero" {
    provide { MensajeroConsola, std.sys.Stdio.Capture } {
        avisar_turno(3)
        assert std.sys.Stdio.Capture.stdout_text()? == "Te toca cobrar, numero 3\n"
    }
}

test "el mensajero mudo no imprime nada" {
    provide { MensajeroMudo, std.sys.Stdio.Capture } {
        avisar_turno(3)
        assert std.sys.Stdio.Capture.stdout_text()? == ""
    }
}
```

| Layer de prueba | Reemplaza a | Para qué |
| --- | --- | --- |
| `std.sys.Stdio.Capture` | La consola | Revisar lo que se imprimió |
| `std.sys.MemFs` | El disco | Leer y escribir archivos en memoria |
| `std.sys.Clock.Fixed` | El reloj | Que la hora siempre sea 0 |
| `std.sys.Clock.Test` | El reloj | Mover la hora a mano |

### Layers con estado: la tanda

Dentro de una layer no puedes cambiar un `let` directamente; el compilador responde `cannot_mutate_immutable_borrow`. Para llevar un saldo usa `std.sync.Shared<std.sync.Mutex<T>>` y cámbialo con `with_mutex`:

```rust
service Caja {
    fn aportar(semana: u64, persona: u64, monto: Aportacion)
    fn pagar(semana: u64, persona: u64, monto: u64)
    fn resultado() -> u64
}

layer CajaAuditor: Caja {
    let entro: std.sync.Shared<std.sync.Mutex<u64>> = std.sync.Shared.new_mutex<u64>(0)
    let salio: std.sync.Shared<std.sync.Mutex<u64>> = std.sync.Shared.new_mutex<u64>(0)

    fn aportar(semana: u64, persona: u64, monto: Aportacion) {
        entro.with_mutex(|mut e: u64| { e = e + monto })
    }
    fn pagar(semana: u64, persona: u64, monto: u64) {
        salio.with_mutex(|mut s: u64| { s = s + monto })
    }
    fn resultado() -> u64 {
        let e: u64 = entro.with_mutex(|mut x: u64| -> u64 { x })
        let s: u64 = salio.with_mutex(|mut x: u64| -> u64 { x })
        if e >= s { e - s } else { s - e }
    }
}

// La misma lógica corre con la layer que imprime o con la que audita:
let diferencia: u64 = provide { CajaAuditor } {
    correr_tanda(10, 1000)
    Caja.resultado()
}
```

El programa completo está en [github.com/Alanbk101/tanda-blood](https://github.com/Alanbk101/tanda-blood).

## Refinement types: tipos con reglas

Un refinement type es un tipo normal con una condición pegada. El compilador revisa la regla antes de dejarte usar el valor.

```rust
type Aportacion = u64 where self > 0
type Personas = u64 where self >= 2 && self <= 20
type Porcentaje = u64 where self <= 100

fn bolsa(personas: Personas, monto: Aportacion) -> u64 {
    personas * monto        // dentro se usan como u64 normales
}
```

### Cuatro formas de crear el valor

| Forma | Ejemplo | Qué pasa si no cumple |
| --- | --- | --- |
| Número fijo | `let m: Aportacion = 1000` | Con `0`, no compila (`contract_violation_static`) |
| Después de un `if` que lo garantiza | `if n >= 1 { let a: Aportacion = n }` | El compilador ve que es seguro |
| `Tipo.check(n)` | `if Aportacion.check(n) is .Some(a) { ... }` | Te da `.None` y tú decides |
| `Tipo(n)` | `Aportacion(n)` | El programa se detiene: `blood trap: assertion_failed` |

Si pasas un `u64` cualquiera donde va un `Aportacion`, el compilador lo rechaza (`type_mismatch`) y te sugiere las tres salidas: un `if`, `Aportacion(x)` o `Aportacion.check(x)`.

```rust
// Forma segura: revisar antes
fn leer_seguro(n: u64) -> u64 {
    if n >= 1 {
        let a: Aportacion = n
        bolsa(10, a)
    } else {
        0
    }
}
```

Para datos que vienen de afuera (lo que escribe un usuario, un archivo), usa `check`. `Tipo(n)` es para cuando un valor inválido sería un error tuyo de programación.

### Contratos en funciones: requires

Una función también puede pedir una condición a quien la llama:

```rust
fn dividir(a: u64, b: u64) -> u64 requires b > 0 {
    a / b
}
```

Si escribes `dividir(1, 0)`, el compilador no lo deja pasar. También existe `ensures` para prometer algo sobre el resultado.

Detalle de la 0.0.19: un refinement type no se puede meter directo en un texto (`"$a"` da `trait_impl` porque no implementa `Show`). Imprime el resultado de una operación con él, como `${bolsa(p, a)}`.

## Pruebas y comandos del día a día

En Blood las pruebas viven junto al código y se corren con `blood test`. No necesitas instalar nada aparte.

```rust
test "la bolsa se calcula bien" {
    let s = Socio { nombre: "Ana", numero: 3 }
    assert s.bolsa(10) == 10000
}
```

- `assert` recibe algo que da `true` o `false`. Con `==`, si falla, te muestra los dos valores.
- Dentro de un `test` puedes usar `?` y `provide` sin declarar `fails` ni `needs`.
- `dbg(valor)` imprime el valor (a stderr) y lo regresa. Sirve para depurar.
- Si el proyecto crece, separa las pruebas en archivos que terminen en `_tests.blood`.

Salida de `blood test`: `ok ... passed=2 failed=0`. Las pruebas que no cambiaron salen como `cached` y no se vuelven a correr.

### Comandos que vas a usar

| Comando | Qué hace |
| --- | --- |
| `blood new nombre` | Crea un proyecto nuevo |
| `blood check` | Revisa que compile, sin ejecutar nada (lo más rápido) |
| `blood run` | Compila y ejecuta `main` |
| `blood test` | Corre las pruebas |
| `blood test -k texto` | Solo las pruebas cuyo nombre tenga ese texto |
| `blood test --failed` | Vuelve a correr las que fallaron |
| `blood lint` | Revisa el estilo; corre al final |
| `blood build` | Crea el ejecutable (en la carpeta del proyecto, con el nombre del paquete) |
| `blood show nombre` | Muestra una definición; con `--sig`, solo su firma |
| `blood update` | Instala la última versión de Blood |

Un ciclo de trabajo cómodo: escribe, `blood check`, `blood test` y al final `blood lint`.

### La documentación viene dentro del compilador

`blood guide` funciona sin internet y siempre corresponde a tu versión instalada.

| Comando | Tema |
| --- | --- |
| `blood guide` | Resumen general y las 5 leyes básicas |
| `blood guide language` | Sintaxis, tipos, structs, enums, ciclos |
| `blood guide effects` | `needs`, `fails`, `provide`, `try/catch`, `defer` |
| `blood guide ownership` | Dueños, préstamos, `mut`, `move` |
| `blood guide testing` | Pruebas, `MemFs`, flags de `blood test` |
| `blood guide std` | Funciones de la librería estándar |
| `blood guide traps` | Errores comunes y qué no existe todavía |
| `blood guide concurrency` | Tareas, canales, mutex |
| `blood guide list` | Todos los temas |

### Lo que hace `blood lint`

Te avisa de cosas que compilan pero huelen mal. Dos avisos que vas a ver seguido:

| Aviso | Significa |
| --- | --- |
| `assertless_test` | Una prueba sin `assert`: pasa haga lo que haga el código |
| `unwired_export` | Una función `pub` probada que ningún código real usa |

## Errores comunes y cómo leerlos

Los mensajes de Blood dicen qué regla falló, en qué línea y casi siempre cómo arreglarlo. Lee la primera línea (el código entre `rejected` y los dos puntos) y el `hint` del final.

```text
[check] rejected service_wiring: this call needs `std.sys.Stdio`, which the
enclosing definition does not hold — write `needs { std.sys.Stdio }` on it
 --> main.blood:3:5
  hint: add `needs { std.sys.Stdio }` after the return type
```

Estos son los que más te vas a topar; todos se provocaron a propósito con Blood 0.0.19:

| Código | Causa típica | Arreglo |
| --- | --- | --- |
| `untyped_literal` | `let x = 5` | Dale tipo: `let x: u64 = 5` |
| `service_wiring` | Usas la consola en una función sin `needs` | Agrega `needs { std.sys.Stdio }` a esa función |
| `missing_provider` | Una layer necesita un service que nadie da | Agrega `needs` a la función que hace el `provide` |
| `use_after_move` | Usas una variable después de pasarla con `move` | Haz `.clone()` antes de moverla |
| `cannot_mutate_immutable_borrow` | Cambias un parámetro que solo era de lectura, o un `let` dentro de una layer | Usa `mut` en el parámetro, o un Mutex en la layer |
| `type_mismatch` | Pasas un `u64` donde va un refinement type | Revísalo con `if`, `Tipo.check(x)` o `Tipo(x)` |
| `contract_violation_static` | Un número fijo rompe una regla (`Aportacion = 0`) | Cambia el valor |
| `unbound_name` | Escribiste `Some(x)` | Escribe `.Some(x)` |
| `trait_impl` | Imprimes un tipo que no implementa `Show` | Imprime un valor derivado o agrega `@derive(Show)` al struct |

### Traps en tiempo de ejecución

Estos no los detecta el compilador; el programa se detiene y muestra dónde:

```text
blood trap: integer_overflow in eD:eD.resta at main.blood:2
backtrace:
  #0 eD_eD.resta
  #1 eD_eD.main
```

| Trap | Causa |
| --- | --- |
| `integer_overflow` | Una resta que da negativo en un `u64`, o un número demasiado grande |
| `division_by_zero` | Dividir entre 0 |
| `bounds_check` | Leer `v[i]` fuera de la lista; usa `v.get(i)` |
| `assertion_failed` | Un `assert` o un refinement type que no se cumplió |

### Lo que Blood no tiene (todavía)

- No hay `import`: escribes rutas completas.
- No hay `as` para convertir tipos: usa `x.to_u64()`, `x.to_i64()`.
- No hay `+` para unir textos: usa `s.push(t)` o interpolación.
- No hay `String`: el texto es `str`.
- No hay `Vec.iter()`: usa `for`, `map`, `filter` o `fold`.
- Los closures solo se escriben en el lugar donde se usan; no se guardan en variables.

## Ejercicios

Van de menos a más. Hazlos en un proyecto nuevo (`blood new practica`) o sobre tu tanda, y comprueba cada uno con una prueba.

### Nivel 1: lo básico

- [ ] Escribe `fn es_par(n: u64) -> bool` y una prueba con 4 y 7. Pista: `n % 2 == 0`.
- [ ] Escribe `fn mayor(a: u64, b: u64) -> u64` usando `if` como expresión.
- [ ] Imprime la tabla del 7 (del 1 al 10) con un `for` y texto con `$`.
- [ ] Crea un `Vec<u64>` con 5 números y calcula su promedio. Cuidado: dividir entre 0 es un trap.

### Nivel 2: tipos y errores

- [ ] Crea `struct Producto { nombre: str, precio: u64, stock: u64 = 0 }` y un método `Producto.valor_inventario`.
- [ ] Crea `enum Pago { Efectivo, Tarjeta { ultimos4: u64 }, Transferencia }` y una función que regrese un texto distinto para cada uno con `match`.
- [ ] Escribe `fn vender(stock: u64, cantidad: u64) -> u64 fails { SinStock }` que falle si no alcanza. Pruébalo con `try/catch`.
- [ ] Usa `??` para que una venta fallida regrese 0.

### Nivel 3: efectos y reglas

- [ ] Crea `type Porcentaje = u64 where self <= 100` y una función `descuento(precio, pct)`. Prueba qué pasa con 150.
- [ ] Crea un service `Notificador` con dos layers: una que imprime y otra muda. Pruébalas con `std.sys.Stdio.Capture`.
- [ ] En tu tanda, agrega una layer `CajaComision` que cobre 2% de cada pago y regrese cuánto se juntó.
- [ ] Cambia el orden de cobro de la tanda (la semana 1 cobra el número 10) y escribe un `test` que lo confirme.

### Reto

- [ ] Lleva la tanda a 20 personas usando `type Personas = u64 where self >= 2 && self <= 20` en `correr_tanda`. Haz que el número de personas venga de una variable y valida con `Personas.check`.

## Recursos

- `blood guide` y sus temas, dentro del compilador.
- [Repositorio de Blood](https://github.com/anomalyco/blood): README, ejemplos en `examples/` y la guía en `docs/guide/`.
- [Guía del lenguaje](https://github.com/anomalyco/blood/blob/main/docs/guide/language.md)
- [Guía de efectos](https://github.com/anomalyco/blood/blob/main/docs/guide/effects.md)
- [Errores comunes (traps)](https://github.com/anomalyco/blood/blob/main/docs/guide/traps.md)
- [Notas de la versión 0.0.19](https://github.com/anomalyco/blood/blob/main/releases/v0.0.19.md)
- [Tu proyecto de la tanda](https://github.com/Alanbk101/tanda-blood)

El README del proyecto, con la explicación de la tanda, está en [README.md](README.md) y el código en [tanda.blood](tanda.blood).
