-- =========================================================
-- setup_sync_config.sql
--
-- Ejecutar UNA SOLA VEZ, contra la base de datos de Supabase
-- (el nodo "principal" / servidor de registro), DESPUES de que
-- el contenedor de SymmetricDS haya arrancado al menos una vez
-- (necesita haber creado las tablas sym_* automaticamente,
-- gracias a auto.config.database=true).
--
-- Como correrlo:
--   psql "postgresql://postgres:TU_PASSWORD@TU_HOST_DIRECTO_SUPABASE:5432/postgres?sslmode=require" -f setup_sync_config.sql
-- =========================================================

-- 1. Grupos de nodos
INSERT INTO sym_node_group (node_group_id, description)
VALUES ('principal', 'Supabase - Nodo Principal')
ON CONFLICT (node_group_id) DO NOTHING;

INSERT INTO sym_node_group (node_group_id, description)
VALUES ('secundario', 'Neon - Nodo Secundario')
ON CONFLICT (node_group_id) DO NOTHING;

-- 2. Enlaces entre grupos: bidireccional, cada uno EMPUJA (push) sus cambios al otro
INSERT INTO sym_node_group_link (source_node_group_id, target_node_group_id, data_event_action)
VALUES ('principal', 'secundario', 'P')
ON CONFLICT (source_node_group_id, target_node_group_id) DO NOTHING;

INSERT INTO sym_node_group_link (source_node_group_id, target_node_group_id, data_event_action)
VALUES ('secundario', 'principal', 'P')
ON CONFLICT (source_node_group_id, target_node_group_id) DO NOTHING;

-- 3. Canal de sincronizacion
INSERT INTO sym_channel (channel_id, processing_order, max_batch_size, enabled, description)
VALUES ('aqpgo_default', 1, 1000, 1, 'Canal principal de sincronizacion aqpgo')
ON CONFLICT (channel_id) DO NOTHING;

-- 4. Routers (una direccion cada uno)
INSERT INTO sym_router (router_id, source_node_group_id, target_node_group_id, router_type, create_time, last_update_time)
VALUES ('principal_a_secundario', 'principal', 'secundario', 'default', current_timestamp, current_timestamp)
ON CONFLICT (router_id) DO NOTHING;

INSERT INTO sym_router (router_id, source_node_group_id, target_node_group_id, router_type, create_time, last_update_time)
VALUES ('secundario_a_principal', 'secundario', 'principal', 'default', current_timestamp, current_timestamp)
ON CONFLICT (router_id) DO NOTHING;

-- 5. Triggers + trigger_router para cada una de tus tablas reales
--    (se genera automaticamente para no escribir 12 tablas x 4 inserts a mano)
DO $$
DECLARE
    tabla TEXT;
    tablas TEXT[] := ARRAY[
        'acompanantes',
        'itinerario_dias',
        'lugares',
        'pagos',
        'paquete_fotos',
        'paquete_lugar',
        'paquete_proveedores',
        'paquetes',
        'proveedores',
        'reservas',
        'ticket_mensajes',
        'tickets',
        'usuarios'
    ];
BEGIN
    FOREACH tabla IN ARRAY tablas LOOP

        -- Trigger de captura de cambios sobre la tabla
        INSERT INTO sym_trigger (
            trigger_id, source_table_name, channel_id,
            last_update_time, create_time
        )
        VALUES (
            tabla || '_trig', tabla, 'aqpgo_default',
            current_timestamp, current_timestamp
        )
        ON CONFLICT (trigger_id) DO NOTHING;

        -- Asociacion trigger -> router (principal -> secundario)
        INSERT INTO sym_trigger_router (
            trigger_id, router_id, initial_load_order,
            last_update_time, create_time
        )
        VALUES (
            tabla || '_trig', 'principal_a_secundario', 100,
            current_timestamp, current_timestamp
        )
        ON CONFLICT (trigger_id, router_id) DO NOTHING;

        -- Asociacion trigger -> router (secundario -> principal)
        INSERT INTO sym_trigger_router (
            trigger_id, router_id, initial_load_order,
            last_update_time, create_time
        )
        VALUES (
            tabla || '_trig', 'secundario_a_principal', 100,
            current_timestamp, current_timestamp
        )
        ON CONFLICT (trigger_id, router_id) DO NOTHING;

    END LOOP;
END $$;

-- Verificacion rapida
SELECT trigger_id, source_table_name FROM sym_trigger ORDER BY source_table_name;