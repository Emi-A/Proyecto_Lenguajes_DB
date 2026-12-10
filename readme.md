# FreshSeat - Sistema de Gestión para Barberías

## Proyecto de Lenguajes de Bases de Datos

FreshSeat es un proyecto académico que permite administrar
la información de una barbería mediante una base de datos Oracle.

El sistema contempla la gestión de:

- Clientes.
- Trabajadores.
- Servicios.
- Horarios.
- Reservaciones y citas.
- Estados de las citas.
- Historial de cambios.
- Asignación de servicios a trabajadores.
- Reportes y estadísticas.
- 
## Tecnologías utilizadas

- Oracle Database.
- SQL y PL/SQL.
- Oracle SQL Developer.
- Python.
- Git y GitHub.
- Flask.
- Oracle SQL Developer Data Modeler.
  
## Avance 2 - Componentes desarrollados

Para este avance se implementaron:

1. Modelo de datos y diccionario.
2. Creación de tablas y relaciones.
3. Carga de datos iniciales.
4. Procedimientos de clientes.
5. Procedimientos de servicios.
6. Procedimientos de trabajadores y horarios.
7. Procedimientos de citas.
8. Funciones de validación.
9. Vistas de consulta.
10. Registro del historial de las citas.
11. Conexión configurable entre Python y Oracle.

Los módulos PL/SQL fueron compilados y se realizaron
pruebas funcionales en Oracle SQL Developer.

## Entrega final - Componentes desarrollados

Para la entrega final se ampliaron los componentes desarrollados en el segundo avance, completando las funcionalidades del sistema y su interfaz gráfica.

Se implementaron los siguientes componentes:

1. Interfaz gráfica desarrollada en Python con Flask.
2. Mantenimiento de las ocho tablas del sistema.
3. Administración de asignaciones de servicios a trabajadores.
4. Mantenimiento de estados de citas.
5. Gestión del historial de citas.
6. Implementación de paquetes PL/SQL.
7. Implementación de triggers para validación y protección de datos.
8. Uso de cursores para consultas y reportes.
9. Implementación de una secuencia para generar folios.
10. Reportes y gráficos estadísticos.
11. Actualización del diccionario de datos.
12. Actualización de la guía de instalación.
13. Pruebas de funcionamiento del sistema.

### Estructuras finales de la base de datos

Estructura y Cantidad 

Tablas 8 
Procedimientos almacenados 43 
Funciones  15 
Vistas  10
Paquetes  10 
Cuerpos de paquetes  10 
Triggers  5 

También se utilizaron cursores para realizar consultas y generar reportes.

### Interfaz gráfica

El sistema cuenta con una aplicación web desarrollada en Python con Flask, que permite administrar la información almacenada en Oracle.

La aplicación incluye los siguientes módulos:

- Resumen general.
- Clientes.
- Servicios.
- Estados de cita.
- Trabajadores.
- Horarios.
- Asignaciones.
- Citas.
- Historial.
- Reportes.

Las operaciones con la base de datos se realizan mediante procedimientos y funciones de Oracle.

### Pruebas realizadas

Se realizaron pruebas en Oracle SQL Developer y desde la interfaz gráfica para comprobar el funcionamiento del sistema.

- Compilación de objetos PL/SQL.
- Consultas mediante vistas.
- Validación de funciones.
- Generación de reportes.
- Generación consecutiva de folios.
- Conexión entre Python y Oracle.
- Ejecución de la interfaz gráfica.
- Registro, consulta, actualización y desactivación de clientes.

Las pruebas de funciones, reportes y secuencia obtuvieron un total de 48 resultados exitosos y 0 fallidos.

## Instalación y configuración

Para instalar y ejecutar el proyecto, consultar:

**[Guía de instalación de FreshSeat](GUIA_INSTALACION.md)**

La guía contiene:

- Requisitos.
- Orden de ejecución de los scripts SQL.
- Configuración de Oracle.
- Instalación de dependencias Python.
- Configuración del wallet, cuando corresponda.
- Ejecución de las pruebas de conexión.
- Verificación de los objetos PL/SQL.

## Organización del repositorio

- `Scripts/`: código SQL y PL/SQL.
- `Python/`: aplicación web y conexión con Oracle.
- `Diccionario de FreshSeat/`: documentación actualizada del modelo de datos.
- `requirements.txt`: dependencias de Python.
- `GUIA_INSTALACION.md`: instrucciones completas.
  
## Bases de datos independientes

Cada integrante del equipo utiliza su propia base de datos Oracle.

Los archivos SQL permiten reproducir las tablas y los
objetos PL/SQL en diferentes bases de datos.

No es necesario compartir usuarios, contraseñas ni wallets.

## Seguridad

El repositorio no debe contener credenciales personales
ni archivos privados del wallet de Oracle.

Cada integrante debe configurar su propia conexión.
