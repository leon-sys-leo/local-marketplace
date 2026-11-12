
-- ============================================================
-- LOCAL MARKETPLACE
-- Initial database schema
-- PostgreSQL / Supabase
-- ============================================================

-- 1. ENUM TYPES

CREATE TYPE public.shop_verification_status AS ENUM (
  'pending',
  'approved',
  'rejected',
  'suspended'
);

CREATE TYPE public.shop_member_role AS ENUM (
  'owner',
  'manager',
  'staff'
);

CREATE TYPE public.order_status AS ENUM (
  'pending_retailer_acceptance',
  'accepted',
  'rejected',
  'expired',
  'preparing',
  'ready_for_dispatch',
  'out_for_delivery',
  'delivered',
  'completed',
  'cancelled'
);

CREATE TYPE public.offer_status AS ENUM (
  'pending',
  'accepted',
  'rejected',
  'expired',
  'cancelled'
);

CREATE TYPE public.delivery_status AS ENUM (
  'assigned',
  'preparing',
  'ready_for_dispatch',
  'out_for_delivery',
  'delivered',
  'cancelled'
);

CREATE TYPE public.payment_status AS ENUM (
  'pending',
  'processing',
  'paid',
  'failed',
  'refunded',
  'partially_refunded'
);


-- 2. USER PROFILES
-- Identity is managed by Supabase Auth.
-- No user-editable admin or privilege field is stored here.

CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT,
  phone TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 3. SHOPS

CREATE TABLE public.shops (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_name TEXT NOT NULL,
  owner_profile_id UUID NOT NULL REFERENCES public.profiles(id),
  address TEXT NOT NULL,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  verification_status public.shop_verification_status
    NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT shops_latitude_range
    CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),

  CONSTRAINT shops_longitude_range
    CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
);


-- 4. SHOP MEMBERS

CREATE TABLE public.shop_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
  profile_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role public.shop_member_role NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT unique_shop_member UNIQUE (shop_id, profile_id)
);


-- 5. PRODUCT CATEGORIES

CREATE TABLE public.categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  parent_category_id UUID REFERENCES public.categories(id),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 6. MASTER PRODUCTS

CREATE TABLE public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID REFERENCES public.categories(id),
  product_name TEXT NOT NULL,
  brand TEXT,
  model_number TEXT,
  description TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 7. PRODUCT VARIANTS

CREATE TABLE public.product_variants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES public.products(id),
  sku TEXT UNIQUE,
  barcode TEXT,
  variant_name TEXT,
  specifications JSONB NOT NULL DEFAULT '{}'::JSONB,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 8. SHOP INVENTORY

CREATE TABLE public.inventory (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id UUID NOT NULL REFERENCES public.shops(id),
  variant_id UUID NOT NULL REFERENCES public.product_variants(id),
  selling_price NUMERIC(12,2) NOT NULL CHECK (selling_price >= 0),
  available_quantity INTEGER NOT NULL DEFAULT 0
    CHECK (available_quantity >= 0),
  reserved_quantity INTEGER NOT NULL DEFAULT 0
    CHECK (reserved_quantity >= 0),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  stock_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT unique_shop_variant UNIQUE (shop_id, variant_id),

  CONSTRAINT valid_inventory_quantities
    CHECK (reserved_quantity <= available_quantity)
);


-- 9. CUSTOMER ORDERS

CREATE TABLE public.orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number TEXT UNIQUE,
  customer_id UUID NOT NULL REFERENCES public.profiles(id),
  shop_id UUID NOT NULL REFERENCES public.shops(id),
  order_status public.order_status NOT NULL
    DEFAULT 'pending_retailer_acceptance',
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  subtotal NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
  delivery_charge NUMERIC(12,2) NOT NULL DEFAULT 0
    CHECK (delivery_charge >= 0),
  total_amount NUMERIC(12,2) NOT NULL DEFAULT 0
    CHECK (total_amount >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 10. ORDER ITEMS
-- Product name and price snapshots preserve the original purchase details.

CREATE TABLE public.order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  inventory_id UUID NOT NULL REFERENCES public.inventory(id),
  product_name_snapshot TEXT NOT NULL,
  unit_price_snapshot NUMERIC(12,2) NOT NULL
    CHECK (unit_price_snapshot >= 0),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  subtotal NUMERIC(12,2) NOT NULL CHECK (subtotal >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 11. RETAILER ORDER OFFERS
-- Offer IDs are identifiers, not bearer authentication tokens.
-- Acceptance must be authorised and validated on the server.

CREATE TABLE public.order_offers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  shop_id UUID NOT NULL REFERENCES public.shops(id),
  offer_status public.offer_status NOT NULL DEFAULT 'pending',
  response_deadline TIMESTAMPTZ NOT NULL,
  responded_at TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT unique_order_shop_offer UNIQUE (order_id, shop_id)
);


-- 12. DELIVERIES

CREATE TABLE public.deliveries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL UNIQUE REFERENCES public.orders(id),
  shop_id UUID NOT NULL REFERENCES public.shops(id),

  delivery_status public.delivery_status
    NOT NULL DEFAULT 'assigned',

  delivery_person_name TEXT,
  delivery_person_phone TEXT,

  last_latitude DOUBLE PRECISION,
  last_longitude DOUBLE PRECISION,
  last_location_updated_at TIMESTAMPTZ,

  delivered_at TIMESTAMPTZ,

  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT delivery_latitude_range
    CHECK (
      last_latitude IS NULL
      OR last_latitude BETWEEN -90 AND 90
    ),

  CONSTRAINT delivery_longitude_range
    CHECK (
      last_longitude IS NULL
      OR last_longitude BETWEEN -180 AND 180
    )
);


-- 13. PRIVATE DELIVERY OTP STORAGE

CREATE SCHEMA IF NOT EXISTS private;

REVOKE ALL ON SCHEMA private
FROM PUBLIC, anon, authenticated;

GRANT USAGE ON SCHEMA private TO service_role;

CREATE TABLE private.delivery_otp_secrets (
  delivery_id UUID PRIMARY KEY
    REFERENCES public.deliveries(id) ON DELETE CASCADE,

  otp_hash TEXT NOT NULL,

  expires_at TIMESTAMPTZ NOT NULL,

  failed_attempts INTEGER NOT NULL DEFAULT 0
    CHECK (failed_attempts >= 0),

  consumed_at TIMESTAMPTZ,

  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

REVOKE ALL ON TABLE private.delivery_otp_secrets
FROM PUBLIC, anon, authenticated;

GRANT ALL ON TABLE private.delivery_otp_secrets
TO service_role;

-- 14. PAYMENTS

CREATE TABLE public.payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES public.orders(id),
  payment_provider TEXT,
  provider_reference TEXT UNIQUE,
  amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
  payment_status public.payment_status NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 15. INDEXES

CREATE INDEX idx_shop_members_profile
  ON public.shop_members(profile_id);

CREATE INDEX idx_shops_verification
  ON public.shops(verification_status);

CREATE INDEX idx_products_category
  ON public.products(category_id);

CREATE INDEX idx_variants_product
  ON public.product_variants(product_id);

CREATE INDEX idx_inventory_shop
  ON public.inventory(shop_id);

CREATE INDEX idx_inventory_variant
  ON public.inventory(variant_id);

CREATE INDEX idx_orders_customer
  ON public.orders(customer_id, created_at DESC);

CREATE INDEX idx_orders_shop
  ON public.orders(shop_id, created_at DESC);

CREATE INDEX idx_order_offers_shop_status
  ON public.order_offers(shop_id, offer_status);

CREATE INDEX idx_deliveries_order
  ON public.deliveries(order_id);

CREATE INDEX idx_payments_order
  ON public.payments(order_id);


-- 16. ENABLE ROW LEVEL SECURITY

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_variants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deliveries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;


-- 17. PROFILE POLICIES

CREATE POLICY profiles_select_own
ON public.profiles
FOR SELECT TO authenticated
USING (id = (SELECT auth.uid()));

CREATE POLICY profiles_update_own
ON public.profiles
FOR UPDATE TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));


-- 18. SHOP POLICIES

CREATE POLICY shops_select_approved_or_member
ON public.shops
FOR SELECT TO authenticated
USING (
  verification_status = 'approved'
  OR EXISTS (
    SELECT 1
    FROM public.shop_members sm
    WHERE sm.shop_id = shops.id
      AND sm.profile_id = (SELECT auth.uid())
      AND sm.is_active = TRUE
  )
);


-- 19. SHOP MEMBER POLICIES

CREATE POLICY shop_members_select_own
ON public.shop_members
FOR SELECT TO authenticated
USING (profile_id = (SELECT auth.uid()));


-- 20. PUBLIC CATALOGUE POLICIES

CREATE POLICY categories_select_active
ON public.categories
FOR SELECT TO anon, authenticated
USING (is_active = TRUE);

CREATE POLICY products_select_active
ON public.products
FOR SELECT TO anon, authenticated
USING (is_active = TRUE);

CREATE POLICY variants_select_active
ON public.product_variants
FOR SELECT TO anon, authenticated
USING (
  is_active = TRUE
  AND EXISTS (
    SELECT 1 FROM public.products p
    WHERE p.id = product_variants.product_id
      AND p.is_active = TRUE
  )
);


-- 21. INVENTORY POLICIES

CREATE POLICY inventory_select_active
ON public.inventory
FOR SELECT TO anon, authenticated
USING (
  is_active = TRUE
  AND available_quantity > reserved_quantity
  AND EXISTS (
    SELECT 1 FROM public.shops s
    WHERE s.id = inventory.shop_id
      AND s.verification_status = 'approved'
  )
);


-- 22. ORDER POLICIES

CREATE POLICY orders_select_customer_or_shop
ON public.orders
FOR SELECT TO authenticated
USING (
  customer_id = (SELECT auth.uid())
  OR EXISTS (
    SELECT 1
    FROM public.shop_members sm
    WHERE sm.shop_id = orders.shop_id
      AND sm.profile_id = (SELECT auth.uid())
      AND sm.is_active = TRUE
  )
);


-- 23. ORDER ITEM POLICIES

CREATE POLICY order_items_select_authorised
ON public.order_items
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.id = order_items.order_id
      AND (
        o.customer_id = (SELECT auth.uid())
        OR EXISTS (
          SELECT 1
          FROM public.shop_members sm
          WHERE sm.shop_id = o.shop_id
            AND sm.profile_id = (SELECT auth.uid())
            AND sm.is_active = TRUE
        )
      )
  )
);


-- 24. ORDER OFFER POLICIES

CREATE POLICY order_offers_select_authorised
ON public.order_offers
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.shop_members sm
    WHERE sm.shop_id = order_offers.shop_id
      AND sm.profile_id = (SELECT auth.uid())
      AND sm.is_active = TRUE
  )
  OR EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.id = order_offers.order_id
      AND o.customer_id = (SELECT auth.uid())
  )
);


-- 25. DELIVERY POLICIES

CREATE POLICY deliveries_select_authorised
ON public.deliveries
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.id = deliveries.order_id
      AND o.customer_id = (SELECT auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.shop_members sm
    WHERE sm.shop_id = deliveries.shop_id
      AND sm.profile_id = (SELECT auth.uid())
      AND sm.is_active = TRUE
  )
);


-- 26. PAYMENT POLICIES

CREATE POLICY payments_select_customer
ON public.payments
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.id = payments.order_id
      AND o.customer_id = (SELECT auth.uid())
  )
);

-- No direct client INSERT, UPDATE or DELETE policies
-- are provided for orders, inventory, offers, deliveries or payments.
-- Privileged writes will be implemented through validated server-side
-- functions with explicit authentication and authorisation checks.
