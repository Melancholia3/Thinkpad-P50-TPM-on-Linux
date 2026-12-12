# Investigación sobre la interacción entre Intel VT-d (IOMMU) y TPM 2.0 en Lenovo ThinkPad P50

**Fecha de actualización:** 12 de diciembre de 2026  
**Estado:** Investigación en curso  
**Plataforma:** Lenovo ThinkPad P50  
**Sistema operativo:** Linux Mint 22.3

---

Este documento esta hecho en español para facilitarme la escritura y retraduccion al ingles posterior

##  Resumen

Este documento presenta una investigación sobre un problema de inicialización de TPM 2.0 observado al habilitar Intel VT-d (IOMMU) en un Lenovo ThinkPad P50 que utiliza Intel Platform Trust Technology (PTT).

Durante las pruebas se observó que el TPM no logra inicializarse correctamente cuando IOMMU está habilitado, mientras que su inicialización funciona al arrancar el sistema con el parámetro `intel_iommu=off`.

El comportamiento fue reproducido utilizando dos versiones del kernel Linux: `6.14.0-37-generic` y `7.0.0-44-generic`.

Durante los arranques con IOMMU habilitado también se identificó un fallo DMAR asociado al identificador de dispositivo PCI `00:12.4`, cuya dirección de acceso DMA reportada coincide con la dirección de control especificada en la tabla ACPI TPM2.

Aunque esta coincidencia constituye una observación relevante, todavía no se ha demostrado una relación causal entre el fallo DMAR y el timeout del TPM.

El objetivo de esta investigación es documentar el comportamiento, analizar las estructuras de firmware involucradas y encontrar una posible explicación que permita utilizar TPM 2.0 e IOMMU simultáneamente.

##  Introducción

Intel VT-d es una tecnología de virtualización de entrada/salida que permite controlar y remapear las operaciones DMA realizadas por dispositivos periféricos.

Por otro lado, TPM 2.0 proporciona funciones de seguridad basadas en hardware o firmware, incluyendo almacenamiento protegido de claves, mediciones de integridad y operaciones criptográficas.

En el ThinkPad P50, la funcionalidad TPM 2.0 es proporcionada mediante Intel PTT.

Durante la preparación de un entorno Linux que cumpliera con los requisitos de seguridad de Easy Anti-Cheat, se identificó que la inicialización del TPM fallaba al habilitar IOMMU.

Esta situación motivó una investigación independiente para determinar si existe una interacción problemática entre el firmware de la plataforma, Intel VT-d y el subsistema TPM del kernel Linux.

##  Plataforma de pruebas

###  Hardware

| Componente | Especificación |
|---|---|
| Modelo | `20EQS43008` |
| Procesador | Intel Core i7-6820HQ |
| Chipset | Intel CM236 |
| GPU dedicada | NVIDIA Quadro M2000M |
| TPM | TPM 2.0 mediante Intel PTT |

### Firmware

| Componente | Versión o estado |
|---|---|
| BIOS | `N1EETA2W`, versión 1.75 |
| Intel Management Engine | 11.8.93.4323 |
| Secure Boot | Habilitado |
| Intel PTT | Habilitado |

### Software

| Componente | Configuración |
|---|---|
| Distribución | Linux Mint 22.3 |
| Base | Ubuntu 24.04 |
| Kernel 1 | `6.14.0-37-generic` |
| Kernel 2 | `7.0.0-44-generic` |
| Controlador NVIDIA | 580.196.07 |

## Antecedentes

Durante la investigación se identificaron reportes relacionados con problemas de Intel IOMMU en otros equipos ThinkPad P.

Entre los antecedentes encontrados se encuentran:

- Un reporte de Red Hat relacionado con ThinkPad P50 y P70 con mismo error y su solucion, cuya solucion quedo fuera de rango al estar debajo de una paywall.
- Una discusión en los foros de Linux Mint que describe un comportamiento similar en un ThinkPad P50.
- Discusiones en LKML relacionadas con ThinkPad P50s y problemas asociados al identificador `00:12.4`.

Estos antecedentes son relevantes porque muestran que los problemas de IOMMU en esta familia de plataformas merecen investigación adicional.

Sin embargo, los reportes corresponden a equipos y configuraciones diferentes. No deben considerarse pruebas de que todos presentan exactamente la misma causa.

Las fuentes originales están recopiladas en [`references.md`](docs/references.md).

##  Metodología experimental

La investigación comenzó con una comparación entre dos configuraciones de arranque:

1. Intel IOMMU habilitado mediante `intel_iommu=on`.
2. Intel IOMMU deshabilitado mediante `intel_iommu=off`.

Se mantuvieron constantes las condiciones de firmware y se repitieron las pruebas utilizando dos versiones del kernel.

Para cada configuración se inspeccionaron:

- Parámetros de arranque.
- Inicialización de Intel IOMMU.
- Mensajes DMAR del kernel.
- Detección del dispositivo TPM.
- Disponibilidad de los nodos `/dev/tpm0` y `/dev/tpmrm0`.
- Comunicación con el TPM mediante `tpm2-tools`.

Posteriormente se extrajeron y analizaron las tablas ACPI para investigar las estructuras relacionadas con TPM, DMA remapping y firmware.

## Resultados experimentales

### Comparación entre kernels

| Kernel | IOMMU | Resultado TPM |
|---|---|---|
| 6.14.0-37-generic | Habilitado | Falla la inicialización |
| 6.14.0-37-generic | Deshabilitado | Inicialización correcta |
| 7.0.0-44-generic | Habilitado | Falla la inicialización |
| 7.0.0-44-generic | Deshabilitado | Inicialización correcta |

Los resultados muestran un comportamiento consistente en las cuatro configuraciones probadas.

### Fallo DMAR

Con IOMMU habilitado se observó el siguiente mensaje:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4] fault addr 0x57fff000 [fault reason 0x02] Present bit in context entry is clear
```

El mensaje identifica:

- Tipo de operación: DMA Read NO_PASID.
- Requester ID: `00:12.4`.
- Dirección reportada: `0x57fff000`.
- Razón del fallo: `0x02`.

La dirección reportada coincide con la dirección de control de la tabla ACPI TPM2.

### Timeout del TPM

Durante los mismos arranques se observaron mensajes como:

```text
tpm tpm0: Operation Timed out
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

Estos mensajes indican que la inicialización del dispositivo TPM no finalizó correctamente.

La coincidencia temporal entre ambos eventos no demuestra que uno sea la causa directa del otro.

### EXP-007a: Kernel personalizado y DMA Alias

Tras los experimentos iniciales, se desarrolló un kernel personalizado para investigar el comportamiento del requester ID `00:12.4`.

La modificación se realizó sobre el archivo `drivers/pci/quirks.c`, utilizando `pci_add_dma_alias()` para registrar el identificador `00:12.4` como alias DMA del dispositivo Intel Management Engine Interface (MEI).

**Información de compilación:**

| Componente | Valor |
|---|---|
| Kernel base | Ubuntu HWE `linux-hwe-7.0` |
| Versión base | `7.0.0-44.44` |
| Kernel personalizado | `7.0.14-p50tpm` |
| Archivo modificado | `drivers/pci/quirks.c` |
| Dispositivo PCI | `00:16.0` |
| Vendor/device ID | `8086:a13a` |
| DMA alias registrado | `00:12.4` |

Durante el arranque, el kernel confirmó el registro del alias:

```text
pci 0000:00:16.0: [8086:a13a]
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

**Cambio observado en el fallo DMAR:**

| Característica | EXP-001 a EXP-006 | EXP-007a |
|---|---|---|
| Requester ID | `00:12.4` | `00:12.4` |
| Dirección DMA | `0x57fff000` | `0x57fff000` |
| Fault reason | `0x02` | `0x06` |
| Descripción | Present bit in context entry is clear | PTE Read access is not set |
| Inicialización TPM | Falla | Falla |

El registro del alias coincidió con un cambio en la razón del fallo IOMMU, de `0x02` a `0x06`.

Sin embargo, el TPM continuó presentando timeouts y no se generaron los dispositivos `/dev/tpm0` ni `/dev/tpmrm0`.

El resultado demuestra que la modificación alteró el comportamiento observado del IOMMU, pero no confirma que el contexto de traducción ni el mapeo de memoria esperado se hayan configurado correctamente.

Tampoco demuestra que el dispositivo MEI sea el origen físico de la transacción DMA.

**Estado:** Alias registrado correctamente; fallo de inicialización TPM persistente.

## Análisis ACPI y DMAR

### Tabla TPM2

La tabla ACPI TPM2 contiene los siguientes valores relevantes:

| Campo | Valor |
|---|---|
| Control Address | `0x57FFF000` |
| Start Method | `0x02` |
| Dispositivo ACPI | `MSFT0101:00` |

La dirección de control coincide con la dirección reportada en el fallo DMAR.

Además, el mapa de recursos del kernel muestra:

```text
57fff000-580fffff : Reserved
  57fff000-57ffffff : MSFT0101:00
```

Esto confirma que el recurso está asociado al dispositivo TPM identificado por ACPI.

###  Tabla DMAR

El análisis de la tabla DMAR permitió identificar estructuras DRHD y RMRR asociadas a otros dispositivos de la plataforma.

No se encontró un Device Scope correspondiente al identificador `00:12.4` en la tabla inspeccionada.

Tampoco se encontró un dispositivo correspondiente en la enumeración PCI convencional ni en la jerarquía sysfs examinada.

El origen de este identificador permanece sin determinar.

### Región MENV

Durante el análisis de las tablas SSDT se identificó una región de operación denominada `MENV`.

Su declaración contiene:

| Campo | Valor |
|---|---|
| Región | `MENV` |
| Dirección | `0x57FA0F98` |
| Longitud | `0x000D` |

Dentro de esta región aparecen los campos `MERV`, `PTTS` y `PTTB`.

Su comportamiento y su posible relación con Intel PTT todavía requieren análisis adicional.
## Modificación experimental del kernel Linux

Como parte de la investigación se construyó un kernel personalizado basado en Ubuntu HWE `linux-hwe-7.0`.

La modificación se realizó en `drivers/pci/quirks.c`, donde se añadió un PCI fixup para el dispositivo Intel MEI identificado como `00:16.0` (`8086:a13a`).

El fixup utiliza `pci_add_dma_alias()` para registrar el requester ID `00:12.4` como alias DMA del dispositivo.

La finalidad de esta modificación fue investigar si asociar ambos identificadores alteraba el comportamiento del IOMMU durante el acceso a la dirección `0x57fff000`.

El kernel resultante fue identificado como `7.0.14-p50tpm`.

La prueba permitió observar un cambio en la razón del fallo DMAR, aunque no consiguió restaurar la inicialización del TPM.

Esta modificación debe considerarse una intervención experimental y no una solución confirmada.

El código del parche y los detalles de compilación deben mantenerse disponibles en el repositorio para permitir su revisión y reproducción.
## Estado del TPM y registro de eventos

Cuando IOMMU se encuentra deshabilitado, el dispositivo TPM aparece disponible mediante:

- `/dev/tpm0`
- `/dev/tpmrm0`

También fue posible consultar propiedades del TPM mediante herramientas de espacio de usuario.

Se inspeccionó el registro de eventos medidos mediante:

```bash
sudo tpm2_eventlog \
/sys/kernel/security/tpm0/binary_bios_measurements
```

En una de las inspecciones se identificaron 145 eventos utilizando SHA-1.

La presencia del registro de eventos confirma que fue posible acceder a esta información durante la configuración con IOMMU deshabilitado.

No se ha realizado una modificación de las PCR ni una limpieza del TPM como parte de estas pruebas.

## Requisitos de Easy Anti-Cheat V2 para Linux

El contexto inicial de esta investigación (y la razon por la cual inicio toda la investigacion) fue la preparación de un entorno Linux que cumpliera con los requisitos de seguridad de Easy Anti-Cheat V2.

Entre los requisitos relevantes para el entorno estudiado se encuentran:

- Secure Boot.
- TPM 2.0.
- IOMMU habilitado.
- Kernel Lockdown.
- Módulos de kernel firmados.
- Configuración de BPF LSM.
- Restricciones relacionadas con kexec.

Durante la investigación se comprobó que algunos de estos requisitos ya estaban presentes, mientras que la inicialización del TPM fallaba al habilitar IOMMU.

Este documento investiga el problema de plataforma y no afirma que el equipo haya superado una validación completa de Easy Anti-Cheat V2.

## Discusión

Los experimentos iniciales demuestran una correlación reproducible entre habilitar Intel IOMMU y el fallo de inicialización del TPM en la configuración probada.

La presencia del fallo DMAR asociado a `00:12.4` y su coincidencia de dirección con el registro TPM2 constituyen elementos importantes para continuar la investigación.

La intervención experimental mediante un kernel personalizado aportó una observación adicional: después de registrar un DMA alias desde el dispositivo MEI `00:16.0`, la razón del fallo IOMMU cambió de `0x02` a `0x06`.

A pesar de este cambio, la inicialización del TPM continuó fallando.

Este comportamiento plantea nuevas preguntas sobre la creación de context entries, las tablas de páginas del IOMMU y los permisos de acceso asociados al requester ID.

Todavía existen varias incógnitas:

- No se ha identificado el origen físico o de firmware de `00:12.4`.
- No se ha determinado quién inicia la operación DMA.
- No se ha demostrado que el acceso DMA esté relacionado directamente con el TPM.
- No se ha verificado que el alias produzca el contexto IOMMU esperado.
- No se ha confirmado que el mapeo de memoria tenga los permisos necesarios.
- No se ha determinado si el problema se origina en firmware, hardware o interacción con el kernel.

Por tanto, cualquier explicación causal debe considerarse una hipótesis hasta contar con evidencia adicional.

##  Limitaciones

Esta investigación presenta varias limitaciones:

- Las pruebas se realizaron sobre un único ThinkPad P50.
- Solo se han comparado dos versiones específicas del kernel.
- No se ha identificado el origen del requester ID `00:12.4`.
- No se ha demostrado una relación causal entre el fallo DMAR y el timeout del TPM.
- Los reportes de otros ThinkPad corresponden a plataformas y configuraciones diferentes.
- La modificación del kernel mediante DMA alias no ha demostrado que el requester ID `00:12.4` corresponda físicamente al dispositivo MEI.
- No se ha verificado la validez del contexto IOMMU ni de las entradas de las tablas de páginas asociadas al alias.
- El cambio de fault reason de `0x02` a `0x06` no representa una resolución del problema.
- El comportamiento del kernel personalizado en modo IOMMU passthrough todavía está pendiente de evaluación.
- La compatibilidad del kernel personalizado con Easy Anti-Cheat V2 no ha sido comprobada.
- No se ha identificado una solución definitiva.

Los resultados no deben generalizarse a todos los equipos ThinkPad ni a todas las distribuciones Linux.

##  Conclusiones y trabajo futuro

## Conclusiones y trabajo futuro

La investigación ha permitido reproducir un fallo de inicialización de TPM 2.0 al habilitar Intel IOMMU en el Lenovo ThinkPad P50 estudiado.

También se identificó una coincidencia entre la dirección de control de la tabla TPM2 y la dirección reportada por un fallo DMAR asociado al requester ID `00:12.4`.

El análisis de las tablas ACPI permitió documentar estructuras relevantes para continuar investigando la interacción entre firmware, DMA remapping y TPM.

Posteriormente, se desarrolló un kernel personalizado que registra `00:12.4` como DMA alias del dispositivo MEI `00:16.0`.

Esta intervención produjo un cambio observable en la razón del fallo IOMMU, pasando de `0x02` a `0x06`. Sin embargo, el TPM continuó sin inicializarse.

Este resultado constituye una nueva evidencia experimental, pero todavía no permite determinar el origen de la transacción DMA ni establecer una causa raíz.

Las próximas etapas se centrarán en:

- Evaluar el comportamiento del kernel personalizado con IOMMU passthrough.
- Investigar el contexto IOMMU y las tablas de páginas asociadas al alias.
- Identificar el origen del requester ID `00:12.4`.
- Profundizar en el análisis AML y la región `MENV`.
- Examinar la interacción entre el controlador TPM CRB, Intel VT-d y el firmware de la plataforma.
- Determinar si existe una modificación que permita utilizar TPM 2.0 e IOMMU simultáneamente sin comprometer el funcionamiento del sistema.

La investigación permanece abierta y no se ha identificado una solución definitiva.

---

##  Referencias

Consultar [`references.md`](docs/references.md) para acceder a las fuentes técnicas, reportes y documentación utilizados durante la investigación.