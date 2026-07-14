-- =====================================================
-- GESTOR DE OBRAS - SCRIPT DE CREACIÓN DE BASE DE DATOS
-- Sistema SaaS Multi-Empresa
-- =====================================================

-- IMPORTANTE: Ejecutar este script en Supabase SQL Editor
-- Dashboard → SQL Editor → New Query → Pegar y ejecutar

-- =====================================================
-- 1. TABLA: companies (Empresas)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    nif TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    phone TEXT,
    address TEXT,
    activity_sector TEXT,
    employee_count TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS para companies
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;

-- Política: Super admins pueden ver todo
CREATE POLICY "Super admins can view all companies" ON public.companies
    FOR SELECT
    USING (
        auth.jwt() ->> 'email' IN ('admin@master.com', 'thiago@gestor.vilanovapinturas.es')
    );

-- Política: Usuarios pueden ver su propia empresa
CREATE POLICY "Users can view own company" ON public.companies
    FOR SELECT
    USING (
        id::text = auth.jwt() ->> 'company_id'
        OR auth.uid()::text = id::text
    );

-- Política: Cualquiera puede insertar (registro de empresa)
CREATE POLICY "Anyone can insert companies" ON public.companies
    FOR INSERT
    WITH CHECK (true);

-- Política: Admins pueden actualizar su empresa
CREATE POLICY "Admins can update own company" ON public.companies
    FOR UPDATE
    USING (
        id::text = auth.jwt() ->> 'company_id'
        OR auth.uid()::text = id::text
    );

-- =====================================================
-- 2. TABLA: settings (Configuración por empresa)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    company_name TEXT,
    nif TEXT,
    address TEXT,
    phone TEXT,
    logo_url TEXT,
    admin_email TEXT,
    activity_sector TEXT,
    employee_count TEXT,
    payment_instructions TEXT,
    comments TEXT,
    terms TEXT,
    currency TEXT DEFAULT 'EUR',
    notifications BOOLEAN DEFAULT true,
    dark_mode BOOLEAN DEFAULT true,
    next_budget_number INTEGER DEFAULT 1,
    next_invoice_number INTEGER DEFAULT 1,
    inventory_categories JSONB DEFAULT '["Materiales", "Herramientas", "EPIs", "Varios"]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id)
);

ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own settings" ON public.settings
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 3. TABLA: employees (Colaboradores)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.employees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL,
    password TEXT,
    phone TEXT,
    role TEXT,
    salary_base NUMERIC DEFAULT 0,
    overtime_rate NUMERIC DEFAULT 0,
    address TEXT,
    dni TEXT,
    status TEXT DEFAULT 'Activo',
    photo_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.employees ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own company employees" ON public.employees
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 4. TABLA: clients (Clientes)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.clients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    nif TEXT,
    contact_person TEXT,
    email TEXT,
    phone TEXT,
    address TEXT,
    city TEXT,
    status TEXT DEFAULT 'Activo',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company clients" ON public.clients
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 5. TABLA: works (Obras)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.works (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
    budget_id UUID,
    start_date DATE,
    end_date DATE,
    status TEXT DEFAULT 'Pendiente',
    progress INTEGER DEFAULT 0,
    description TEXT,
    total_budget NUMERIC DEFAULT 0,
    total_costs NUMERIC DEFAULT 0,
    payment_status TEXT DEFAULT 'Pendiente',
    paid_amount NUMERIC DEFAULT 0,
    signature_data TEXT,
    tasks JSONB DEFAULT '[]'::jsonb,
    assigned_employees JSONB DEFAULT '[]'::jsonb,
    photos JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.works ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company works" ON public.works
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 6. TABLA: budgets (Presupuestos)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.budgets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
    client_name TEXT,
    date DATE,
    validity TEXT,
    concept TEXT,
    items JSONB DEFAULT '[]'::jsonb,
    payment_instructions TEXT,
    deposit_type TEXT DEFAULT 'none',
    deposit_value NUMERIC DEFAULT 0,
    planned_start_date DATE,
    comments TEXT,
    terms TEXT,
    status TEXT DEFAULT 'Borrador',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company budgets" ON public.budgets
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 7. TABLA: invoices (Facturas)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    number TEXT NOT NULL,
    budget_id UUID REFERENCES public.budgets(id) ON DELETE SET NULL,
    client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
    client_name TEXT,
    date DATE,
    due_date DATE,
    concept TEXT,
    items JSONB DEFAULT '[]'::jsonb,
    payment_instructions TEXT,
    deposit_type TEXT DEFAULT 'none',
    deposit_value NUMERIC DEFAULT 0,
    comments TEXT,
    terms TEXT,
    status TEXT DEFAULT 'Emitida',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.invoices ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company invoices" ON public.invoices
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 8. TABLA: expenses (Gastos)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    work_id UUID REFERENCES public.works(id) ON DELETE SET NULL,
    date DATE,
    description TEXT,
    category TEXT,
    amount NUMERIC DEFAULT 0,
    receipt_photo TEXT,
    items JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company expenses" ON public.expenses
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 9. TABLA: tasks (Tareas del Calendario)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    type TEXT,
    title TEXT NOT NULL,
    date DATE,
    assigned_to TEXT,
    address TEXT,
    work_id UUID REFERENCES public.works(id) ON DELETE SET NULL,
    note TEXT,
    description TEXT,
    is_global BOOLEAN DEFAULT false,
    reward_value NUMERIC DEFAULT 0,
    estimated_hours NUMERIC DEFAULT 0,
    status TEXT DEFAULT 'Pendiente',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company tasks" ON public.tasks
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 10. TABLA: services (Servicios Predefinidos)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    description TEXT,
    default_rate NUMERIC DEFAULT 0,
    default_iva NUMERIC DEFAULT 21,
    sub_tasks JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company services" ON public.services
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 11. TABLA: providers (Proveedores)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.providers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    cif TEXT,
    email TEXT,
    phone TEXT,
    address TEXT,
    category TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.providers ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company providers" ON public.providers
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 12. TABLA: requests (Solicitudes de Empleados)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    employee_id UUID REFERENCES public.employees(id) ON DELETE CASCADE,
    employee_name TEXT,
    type TEXT,
    date DATE,
    requested_date DATE,
    description TEXT,
    amount NUMERIC DEFAULT 0,
    status TEXT DEFAULT 'Pendiente',
    admin_observations TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company requests" ON public.requests
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 13. TABLA: time_entries (Registro de Tiempo)
-- =====================================================
CREATE TABLE IF NOT EXISTS public.time_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    employee_id UUID REFERENCES public.employees(id) ON DELETE CASCADE,
    type TEXT,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    photo_url TEXT,
    latitude NUMERIC,
    longitude NUMERIC,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.time_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company time entries" ON public.time_entries
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- 14. TABLA: stock (Inventario) - OPCIONAL
-- =====================================================
CREATE TABLE IF NOT EXISTS public.stock (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    category TEXT,
    quantity NUMERIC DEFAULT 0,
    unit TEXT,
    min_stock NUMERIC DEFAULT 0,
    last_update TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE public.stock ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own company stock" ON public.stock
    FOR ALL
    USING (company_id::text = auth.jwt() ->> 'company_id' OR auth.jwt() ->> 'email' IN ('admin@master.com'));

-- =====================================================
-- ÍNDICES PARA MEJORAR RENDIMIENTO
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_employees_company ON public.employees(company_id);
CREATE INDEX IF NOT EXISTS idx_clients_company ON public.clients(company_id);
CREATE INDEX IF NOT EXISTS idx_works_company ON public.works(company_id);
CREATE INDEX IF NOT EXISTS idx_budgets_company ON public.budgets(company_id);
CREATE INDEX IF NOT EXISTS idx_invoices_company ON public.invoices(company_id);
CREATE INDEX IF NOT EXISTS idx_expenses_company ON public.expenses(company_id);
CREATE INDEX IF NOT EXISTS idx_tasks_company ON public.tasks(company_id);
CREATE INDEX IF NOT EXISTS idx_tasks_date ON public.tasks(date);
CREATE INDEX IF NOT EXISTS idx_services_company ON public.services(company_id);
CREATE INDEX IF NOT EXISTS idx_providers_company ON public.providers(company_id);
CREATE INDEX IF NOT EXISTS idx_requests_company ON public.requests(company_id);
CREATE INDEX IF NOT EXISTS idx_time_entries_company ON public.time_entries(company_id);
CREATE INDEX IF NOT EXISTS idx_stock_company ON public.stock(company_id);

-- =====================================================
-- TRIGGERS PARA UPDATED_AT
-- =====================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON public.companies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_settings_updated_at BEFORE UPDATE ON public.settings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employees_updated_at BEFORE UPDATE ON public.employees
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_clients_updated_at BEFORE UPDATE ON public.clients
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_works_updated_at BEFORE UPDATE ON public.works
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_budgets_updated_at BEFORE UPDATE ON public.budgets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_invoices_updated_at BEFORE UPDATE ON public.invoices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_expenses_updated_at BEFORE UPDATE ON public.expenses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON public.tasks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_services_updated_at BEFORE UPDATE ON public.services
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_providers_updated_at BEFORE UPDATE ON public.providers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_requests_updated_at BEFORE UPDATE ON public.requests
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_stock_updated_at BEFORE UPDATE ON public.stock
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- CREAR USUARIO MASTER ADMIN EN AUTH
-- =====================================================

-- NOTA: Esto debe hacerse manualmente en Supabase Dashboard
-- Authentication → Users → Add User
-- Email: admin@master.com
-- Password: master2026
-- User Metadata: {"user_role": "super-admin"}

-- =====================================================
-- VERIFICACIÓN FINAL
-- =====================================================

SELECT 
    'companies' as table_name, COUNT(*) as row_count FROM public.companies
UNION ALL
SELECT 'settings', COUNT(*) FROM public.settings
UNION ALL
SELECT 'employees', COUNT(*) FROM public.employees
UNION ALL
SELECT 'clients', COUNT(*) FROM public.clients
UNION ALL
SELECT 'works', COUNT(*) FROM public.works
UNION ALL
SELECT 'budgets', COUNT(*) FROM public.budgets
UNION ALL
SELECT 'invoices', COUNT(*) FROM public.invoices
UNION ALL
SELECT 'expenses', COUNT(*) FROM public.expenses
UNION ALL
SELECT 'tasks', COUNT(*) FROM public.tasks
UNION ALL
SELECT 'services', COUNT(*) FROM public.services
UNION ALL
SELECT 'providers', COUNT(*) FROM public.providers
UNION ALL
SELECT 'requests', COUNT(*) FROM public.requests
UNION ALL
SELECT 'time_entries', COUNT(*) FROM public.time_entries
UNION ALL
SELECT 'stock', COUNT(*) FROM public.stock;

-- =====================================================
-- FIN DEL SCRIPT
-- =====================================================

-- ✅ Si ves esta tabla con todas las tablas, ¡el script se ejecutó correctamente!
