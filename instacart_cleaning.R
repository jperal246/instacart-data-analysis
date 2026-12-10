# =============================================================================
# Instacart Market Basket Analysis: load, link, and clean
# =============================================================================
# Expects these files in DATA_DIR:
#   aisles.csv, departments.csv, products.csv, orders.csv,
#   order_products__prior.csv, order_products__train.csv
#
# Output: a cleaned, fully joined table saved to OUT_DIR as .rds
# Memory: the joined table is ~33M rows. 16 GB RAM is comfortable, 8 GB is tight.
# =============================================================================

# ---- 0. Setup ---------------------------------------------------------------
library(tidyverse)   # readr, dplyr, stringr, forcats
library(janitor)     # clean_names(), get_dupes()

DATA_DIR <- "C:/Users/sofia/Downloads/food_cart"
OUT_DIR  <- "output"
dir.create(OUT_DIR, showWarnings = FALSE)

# ---- 1. Load (explicit column types = faster and uses less memory) ----------
aisles <- read_csv(
  file.path(DATA_DIR, "aisles.csv"),
  col_types = cols(aisle_id = col_integer(), aisle = col_character())
)

departments <- read_csv(
  file.path(DATA_DIR, "departments.csv"),
  col_types = cols(department_id = col_integer(), department = col_character())
)

products <- read_csv(
  file.path(DATA_DIR, "products.csv"),
  col_types = cols(
    product_id    = col_integer(),
    product_name  = col_character(),
    aisle_id      = col_integer(),
    department_id = col_integer()
  )
)

orders <- read_csv(
  file.path(DATA_DIR, "orders.csv"),
  col_types = cols(
    order_id               = col_integer(),
    user_id                = col_integer(),
    eval_set               = col_character(),
    order_number           = col_integer(),
    order_dow              = col_integer(),
    order_hour_of_day      = col_integer(),
    days_since_prior_order = col_double()
  )
)

op_cols <- cols(
  order_id          = col_integer(),
  product_id        = col_integer(),
  add_to_cart_order = col_integer(),
  reordered         = col_integer()
)
op_prior <- read_csv(file.path(DATA_DIR, "order_products__prior.csv"), col_types = op_cols)
op_train <- read_csv(file.path(DATA_DIR, "order_products__train.csv"), col_types = op_cols)

# ---- 2. Standardise column names -------------------------------------------
aisles      <- clean_names(aisles)
departments <- clean_names(departments)
products    <- clean_names(products)
orders      <- clean_names(orders)
op_prior    <- clean_names(op_prior)
op_train    <- clean_names(op_train)

# ---- 3. Check keys BEFORE joining (catches problems early) ------------------
stopifnot(
  "aisle_id not unique in aisles"           = !anyDuplicated(aisles$aisle_id),
  "department_id not unique"                = !anyDuplicated(departments$department_id),
  "product_id not unique in products"       = !anyDuplicated(products$product_id),
  "order_id not unique in orders"           = !anyDuplicated(orders$order_id)
)

# Orphan key checks: every foreign key should exist in its parent table
cat("Products with unknown aisle_id:      ", sum(!products$aisle_id %in% aisles$aisle_id), "\n")
cat("Products with unknown department_id: ", sum(!products$department_id %in% departments$department_id), "\n")

# ---- 4. Combine the two order_products tables -------------------------------
# prior and train should not overlap; verify before stacking
stopifnot(
  "Orders appear in both prior and train" = length(intersect(op_prior$order_id, op_train$order_id)) == 0
)

order_products <- bind_rows(op_prior, op_train)
rm(op_prior, op_train)

# ---- 5. Clean each table individually --------------------------------------

## 5a. Products / aisles / departments
products <- products %>%
  mutate(product_name = str_squish(product_name))   # trim stray whitespace

aisles <- aisles %>% mutate(aisle = str_squish(aisle))
departments <- departments %>% mutate(department = str_squish(department))

# Known quirk: some products sit in aisle "missing" (id 100) and
# department "missing" (id 21). Convert these labels to NA so they are
# treated as truly unknown rather than as a real category.
aisles <- aisles %>%
  mutate(aisle = na_if(str_to_lower(aisle), "missing"))
departments <- departments %>%
  mutate(department = na_if(str_to_lower(department), "missing"))

products_full <- products %>%
  left_join(aisles, by = "aisle_id") %>%
  left_join(departments, by = "department_id")

cat("Products with missing aisle:      ", sum(is.na(products_full$aisle)), "\n")
cat("Products with missing department: ", sum(is.na(products_full$department)), "\n")

## 5b. Orders
orders <- orders %>%
  mutate(
    eval_set = factor(eval_set, levels = c("prior", "train", "test")),
    # days_since_prior_order is NA only for a customer's first order.
    # That is expected, so flag it rather than imputing.
    is_first_order = order_number == 1L,
    # Instacart does not document the day coding. 0 = Sunday is the common
    # assumption, so treat the labels as an assumption, not a fact.
    order_dow_label = factor(
      order_dow,
      levels = 0:6,
      labels = c("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")
    )
  )

# Sanity checks on orders
stopifnot(
  "order_dow outside 0-6"        = all(orders$order_dow %in% 0:6),
  "order_hour outside 0-23"      = all(orders$order_hour_of_day %in% 0:23),
  "days_since_prior outside 0-30" = all(orders$days_since_prior_order %in% c(NA, 0:30))
)

na_not_first <- orders %>%
  filter(is.na(days_since_prior_order), !is_first_order) %>%
  nrow()
cat("Unexpected NA days_since_prior_order (non-first orders):", na_not_first, "\n")

## 5c. Order-products
stopifnot(
  "reordered not 0/1" = all(order_products$reordered %in% 0:1)
)

# Duplicate (order_id, product_id) pairs would inflate basket counts
dupe_pairs <- order_products %>%
  count(order_id, product_id) %>%
  filter(n > 1) %>%
  nrow()
cat("Duplicate order_id/product_id pairs:", dupe_pairs, "\n")

order_products <- order_products %>%
  distinct(order_id, product_id, .keep_all = TRUE)

# ---- 6. Join everything -----------------------------------------------------
# Test-set orders have no rows in order_products, so they drop out here.
# Use left_join from orders instead if you want to keep them.
instacart <- order_products %>%
  left_join(products_full, by = "product_id") %>%
  left_join(orders, by = "order_id")

rm(order_products)
gc()

# ---- 7. Post-join validation ------------------------------------------------
cat("\nRows after join:", format(nrow(instacart), big.mark = ","), "\n")

# Any order or product that failed to match its parent?
cat("Rows with no order match:   ", sum(is.na(instacart$user_id)), "\n")
cat("Rows with no product match: ", sum(is.na(instacart$product_name)), "\n")

# Missing values per column
instacart %>%
  summarise(across(everything(), ~ sum(is.na(.x)))) %>%
  pivot_longer(everything(), names_to = "column", values_to = "n_missing") %>%
  filter(n_missing > 0) %>%
  print()

# ---- 8. Final type tidy-up and column order ---------------------------------
instacart <- instacart %>%
  mutate(
    reordered  = as.logical(reordered),
    department = as.factor(department),
    aisle      = as.factor(aisle)
  ) %>%
  select(
    order_id, user_id, eval_set, order_number,
    order_dow, order_dow_label, order_hour_of_day,
    days_since_prior_order, is_first_order,
    product_id, product_name, aisle_id, aisle, department_id, department,
    add_to_cart_order, reordered
  ) %>%
  arrange(order_id, add_to_cart_order)

glimpse(instacart)

# ---- 9. Save ----------------------------------------------------------------
saveRDS(instacart, file.path(OUT_DIR, "instacart_clean.rds"))

# Top departments
instacart %>% count(department, sort = TRUE)

# Products with unknown department (the "missing" ones, now NA)
sum(is.na(instacart$department))

# Orders per customer
instacart %>% distinct(order_id, user_id) %>% count(user_id) %>% summary()


set.seed(42)   # makes the sample reproducible

keep_users <- instacart %>%
  distinct(user_id) %>%
  slice_sample(prop = 0.35)

tableau_sample <- instacart %>%
  semi_join(keep_users, by = "user_id") %>%
  mutate(
    # "Null" in Tableau charts is confusing, so label unknowns explicitly
    department = fct_na_value_to_level(department, level = "unknown"),
    aisle      = fct_na_value_to_level(aisle, level = "unknown")
  )

nrow(tableau_sample)   # should be around 11.8 million, under the 15M limit

data.table::fwrite(tableau_sample,
                   "C:/Users/sofia/Downloads/food_cart/instacart_tableau_sample.csv")
