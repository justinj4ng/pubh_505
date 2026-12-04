# Lab 8
# justin.jang@yale.edu
# @justinj4ng

rm(list=ls())
graphics.off()

library("MASS")
library("epitools")

setwd("~/pubh_505")
nhanes_raw = read.csv("NHANES_DemoBMX.csv")


# 1. load, subset, drop >80% missing columns, keep complete cases
names(nhanes_raw) = tolower(names(nhanes_raw))

# keep age, race-ethnicity, gender, and every BMX variable
keep_cols = c("ridageyr", "ridreth1", "riagendr",
              grep("^bmx", names(nhanes_raw), value = TRUE))
nhanes = nhanes_raw[, keep_cols]

# drop any variable with more than 80 percent missingness
prop_missing = colMeans(is.na(nhanes))
nhanes = nhanes[, prop_missing <= 0.80]

# reduce to complete cases
nhanes = nhanes[complete.cases(nhanes), ]

cat("Observations (participants):", nrow(nhanes), "\n")
cat("Variables (columns):", ncol(nhanes), "\n")
### OUTPUT:
# Observations (participants): 6872 
# Variables (columns): 10 
# (bmxrecum and bmxhead dropped: 88.4% and 97.5% missing)



# 2. linear regression: weight (kg) ~ gender

# riagendr is numeric (1 = male, 2 = female), so the slope is the
# mean difference in weight for female (2) relative to male (1).
fit_gender = lm(bmxwt ~ riagendr, data = nhanes)
slope_gender = round(coef(fit_gender)["riagendr"], 3)

cat("Slope for gender:", slope_gender, "kg (female minus male)\n")

### OUTPUT:
# Slope for gender: -8.348 kg (female minus male)
# (females weigh 8.348 kg less than males on average)


# 3. logistic regression: categorical weight ~ gender

# exactly 75 kg counts as 'light'. Factor levels are ordered so that
# 'light' is the reference and glm() models the odds of being 'heavy'.
nhanes$cat = ifelse(nhanes$bmxwt <= 75, "light", "heavy")
nhanes$cat = factor(nhanes$cat, levels = c("light", "heavy"))

fit_logit = glm(cat ~ riagendr, data = nhanes, family = binomial)
logodds_gender = round(coef(fit_logit)["riagendr"], 3)

cat("Log-odds coefficient for gender:", logodds_gender,
    "(change in log-odds of being heavy (>75 kg), female vs male)\n")

### OUTPUT:
# Log-odds coefficient for gender: -0.801 (change in log-odds of being heavy (>75 kg), female vs male)



# 4. odds ratio from the logistic regression

or_logit = round(exp(coef(fit_logit)["riagendr"]), 3)

cat("Odds ratio (logistic):", or_logit, "\n")
cat("Interpretation: the odds of being heavy (>75 kg) rather than light",
    "(<=75 kg) for females are", or_logit, "times the odds for males.\n")

### OUTPUT:
# Interpretation: the odds of being heavy (>75 kg) rather than light (<=75 kg) for females are 0.449 times the odds for males.

# 5. odds ratio from a 2x2 table via epitools


nhanes$gender_f = factor(nhanes$riagendr, levels = c(1, 2),
                         labels = c("male", "female"))
tab_wt = table(nhanes$gender_f, nhanes$cat)
print(tab_wt)

or_epi = epitools::oddsratio(tab_wt, method = "wald")
or_epi_est = round(or_epi$measure["female", "estimate"], 3)

cat("Odds ratio (epitools, Wald):", or_epi_est, "\n")
cat("Interpretation: the odds of being heavy (>75 kg) rather than light",
    "(<=75 kg) for females are", or_epi_est, "times the odds for males.\n")

### OUTPUT:
# Interpretation: the odds of being heavy (>75 kg) rather than light (<=75 kg) for females are 0.449 times the odds for males.



# 6. multivariable linear regression: weight (kg)

nhanes$cat = NULL
nhanes$gender_f = NULL    # helper column from item 5, not in the lab data

# (a) ridreth1 left as loaded (integer, treated as numeric)
fit_multi_int = lm(bmxwt ~ bmxht + ridageyr + ridreth1, data = nhanes)
slope_ht_int = round(coef(fit_multi_int)["bmxht"], 3)

# (b) ridreth1 forced to factor (inside the formula; nhanes is unchanged)
fit_multi_fac = lm(bmxwt ~ bmxht + ridageyr + factor(ridreth1),
                   data = nhanes)
slope_ht_fac = round(coef(fit_multi_fac)["bmxht"], 3)

cat("Height slope, ridreth1 as integer:", slope_ht_int, "kg per cm\n")
cat("Height slope, ridreth1 as factor:", slope_ht_fac, "kg per cm\n")

### OUTPUT:
# Height slope, ridreth1 as integer: 1.092 kg per cm
# Height slope, ridreth1 as factor: 1.071 kg per cm



# 7. full model using dot notation
nhanes$ridreth1 = factor(nhanes$ridreth1)
fit_full = lm(bmxwt ~ ., data = nhanes)
slope_ht_full = round(coef(fit_full)["bmxht"], 3)

cat("An increase in 1cm of height is associated with", slope_ht_full, "kg predicted weight, holding all predictors constant.\n")

### OUTPUT:
# An increase in 1cm of height is associated with 0.712 kg predicted weight, holding all predictors constant.



# 8. stepAIC optimization

# (a) free optimization
fit_step_free = MASS::stepAIC(fit_full, direction = "both", trace = 0)
cat("Variables kept (free):\n")
print(names(coef(fit_step_free)))

# (b) force arm length (bmxarml) in using the lower scope
fit_step_forced = MASS::stepAIC(
  fit_full,
  scope = list(lower = ~ bmxarml, upper = formula(fit_full)),
  direction = "both",
  trace = 0
)
slope_ht_forced = round(coef(fit_step_forced)["bmxht"], 3)

cat("Variables kept (arm length forced in):\n")
print(names(coef(fit_step_forced)))
cat("Height slope, forced-in model:", slope_ht_forced, "kg per cm\n")


### OUTPUT:
# Variables kept (arm length forced in):
# [1] "(Intercept)" "ridageyr"    "ridreth12"   "ridreth13"   "ridreth14"   "ridreth15"   "riagendr"   
# [8] "bmxht"       "bmxbmi"      "bmxarml"     "bmxwaist"   

# Height slope, forced-in model: 0.712 kg per cm
