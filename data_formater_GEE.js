var states = ee.FeatureCollection("TIGER/2018/States")
	
var taxa_abbr = 'ZM' //Change to your taxa
var state_abbr = 'MN' //Change to your state

var my_scale = 1000


///////////////////////////////////////////////
var renameBands_wq = function(image) {
  return image.select(
    ['b1', 'b2', 'b3', 'b4', 'b5'],
    ['Ca','pH', 'Nitrogen', 'DO', 'Phos']
  );
};

var renameBands_bio = function(image) {
  return image.select(
    ['b1', 'b2', 'b3', 'b4', 'b5', 'b6'],
    ['Inv_Algae', 'Inv_Crustaceans', 'Inv_Fish', 'Inv_Mollusks',
    'Inv_Plants', 'Inv_Richness']
  );
};

var renameBands_dist = function(image) {
  return image.select(
    ['b1', 'b2', 'b3'],
    ['Distance_Roads', 'Distance_Roads_Normalized', 'Distance_River']
  );
};
// =============================================================================
// GAP-FILL GLOBAL HUMAN MODIFICATION
// =============================================================================

var fill_missing_ghm = function(image, max_distance_pixels) {

  // Select the original gHM band.
  var ghm = image.select('gHM');

  // Identify missing pixels.
  var missing = ghm.mask().not();

  // Find the first valid neighboring value.
  var filled = ghm.reduceNeighborhood({
    reducer: ee.Reducer.firstNonNull(),
    kernel: ee.Kernel.circle({
      radius: max_distance_pixels,
      units: 'pixels'
    }),
    skipMasked: false
  });

  // Fill missing pixels while preserving original values.
  var result = ghm.unmask(filled)
    .rename('gHM');

  return result;
};


// Apply gap filling to the imported RSD image.
var ghm_filled = fill_missing_ghm(rsd, 25);

// Replace original gHM band with gap-filled version.
var rsd_filled = rsd
  .addBands(ghm_filled, null, true);

print('Gap-filled gHM', ghm_filled);
///////////////////////////////////////////////////////////////////////////////////////////////
var wq_renamed = renameBands_wq(_wq)
print(wq_renamed)

var bio_renamed = renameBands_bio(bio)
print(bio_renamed)

var dist_renamed = renameBands_dist(dist)
print(dist_renamed)
var region = states.filter(ee.Filter.eq("STUSPS", state_abbr)).geometry()
var predictors = rsd_filled.addBands([wq_renamed, bio_renamed, dist_renamed]).clip(region)

print(predictors)
Map.addLayer(predictors)

Export.image.toAsset({
  image: training_predictors,
  description: state_abbr  + taxa_abbr + '_predictors',
  assetId: state_abbr  + taxa_abbr + '_predictors',
  crs: "EPSG:5070",
  region: region,
  scale: my_scale
});

Export.image.toDrive({
  image: predictors.toFloat(),  // your full predictor stack
  description: state_abbr + '_' + taxa_abbr + '_predictors',
  crs: "EPSG:5070",
  scale: my_scale,
  region: region,
  maxPixels: 1e13
});
