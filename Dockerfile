# Imagen oficial de SymmetricDS (JumpMind), incluye JDBC de Postgres
FROM jumpmind/symmetricds:latest

# Copiamos las configuraciones de los dos "engines" (Supabase y Neon)
# dentro de la carpeta que SymmetricDS escanea al arrancar.
COPY engines/ /opt/symmetric-ds/engines/

# Puerto HTTP que usa SymmetricDS para sincronizar (Render lo mapea solo)
EXPOSE 31415