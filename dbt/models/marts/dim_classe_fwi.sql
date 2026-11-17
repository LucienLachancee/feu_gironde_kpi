select classe_fwi_code, classe_fwi_libelle, fwi_min, fwi_max, ordre
from {{ ref('ref_classes_fwi') }}
