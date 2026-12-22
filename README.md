# Gobernanza de GitHub

Este repositorio reúne las políticas y plantillas compartidas de la organización.
Personaliza los documentos antes de publicarlos. Para usar las plantillas como
valores predeterminados de una organización, consulta la documentación de GitHub
sobre archivos de salud comunitaria y el repositorio público `.github`.

- [Contribución](CONTRIBUTING.md)
- [Código de conducta](CODE_OF_CONDUCT.md)
- [Seguridad](SECURITY.md)
- [Propietarios](.github/CODEOWNERS)

Al publicar, el generador intenta proteger las ramas con pull request y dos
aprobaciones para main, una para green, fix y patch, y ninguna para develop,
también para administradores.
Esto requiere permisos y un plan de GitHub compatible. No se configuran checks de CI.

Las ramas iniciales son main, green, develop, fix y patch. Todas parten del
mismo commit; su uso y las promociones entre ellas deben definirse por el equipo.
Crear estas ramas aquí no las crea en otros repositorios.
El generador consulta config/policy.json en main al publicar repositorios
en la organización seleccionada. Los cambios a ese archivo deben publicarse en main.
También consulta governance/teams.json para crear y asignar equipos en la
organización seleccionada durante la publicación.

Para reconciliar otra organización configura GOVERNANCE_TARGET_ORG y el secreto
ORG_GOVERNANCE_TOKEN. El workflow usa dry-run por defecto; GOVERNANCE_AUTO_APPLY
debe ser true para aplicar automáticamente. Los rulesets están deshabilitados
en config/policy.json hasta que los actives expresamente. Consulta scripts y
rulesets antes de usarlos: pueden afectar múltiples repositorios.
