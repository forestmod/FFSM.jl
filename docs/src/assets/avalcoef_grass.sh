# GRASS GIS commands used to build the availability coefficient of the reference data
# (protected areas by IUCN category and altimetry). Run them in a GRASS session.

## Protected areas by IUCN categories ##

# Use he same method of CLC to compute the area in the pixel of protected areas for each IUCN category
g.region -p res=20
v.to.rast cdda_1a_v out=cdda_1a_r20m type=area use=val val=400
v.to.rast cdda_1b_v out=cdda_1b_r20m type=area use=val val=400
v.to.rast cdda_2_v out=cdda_2_r20m type=area use=val val=400
v.to.rast cdda_3_v out=cdda_3_r20m type=area use=val val=400
v.to.rast cdda_4_v out=cdda_4_r20m type=area use=val val=400
v.to.rast cdda_5_v out=cdda_5_r20m type=area use=val val=400
v.to.rast cdda_6_v out=cdda_6_r20m type=area use=val val=400
# Fill the nulls or the r.mapcalc command will not work: (attention this will create huge files!)
r.null map=cdda_1a_r20m null=0
r.null map=cdda_1b_r20m null=0
r.null map=cdda_2_r20m null=0
r.null map=cdda_3_r20m null=0
r.null map=cdda_4_r20m null=0
r.null map=cdda_5_r20m null=0
r.null map=cdda_6_r20m null=0

# Often there are overlapping, e.g. a national park that embeds a strict reserve 
# Remove overlappings following the order between IUCN categories:
# 1a, 3, 4, 1b, 2, 5, 6
# Set cdda_6_r20m equal to zero if any of the other layer is different than zero
r.mapcalc 'cdda_6_r20m =                            \
  if(   cdda_1a_r20m == 0 && cdda_3_r20m  == 0   \
     && cdda_4_r20m  == 0 && cdda_1b_r20m == 0   \
     && cdda_2_r20m  == 0 && cdda_5_r20m  == 0,  \
     cdda_6_r20m,0)'
r.mapcalc 'cdda_5_r20m =                         \
  if(   cdda_1a_r20m == 0 && cdda_3_r20m  == 0   \
     && cdda_4_r20m  == 0 && cdda_1b_r20m == 0   \
     && cdda_2_r20m  == 0,                       \
     cdda_5_r20m,0)'     
r.mapcalc 'cdda_2_r20m =                         \
  if(   cdda_1a_r20m == 0 && cdda_3_r20m  == 0   \
     && cdda_4_r20m  == 0 && cdda_1b_r20m == 0,  \
     cdda_2_r20m,0)'       
r.mapcalc 'cdda_1b_r20m =                        \
  if(   cdda_1a_r20m == 0 && cdda_3_r20m  == 0   \
     && cdda_4_r20m  == 0,                       \
     cdda_1b_r20m,0)'       
r.mapcalc 'cdda_4_r20m =                        \
  if(   cdda_1a_r20m == 0 && cdda_3_r20m  == 0,   \
     cdda_4_r20m,0)'       
r.mapcalc 'cdda_3_r20m =    \
  if(   cdda_1a_r20m == 0,  \
     cdda_3_r20m,0)' 

# Compute the area of each type of protected area within the 8x8km pixels
g.region -p res=8000
r.resamp.stats cdda_1a_r20m out=cdda_1a_r8km method=sum
r.resamp.stats cdda_1b_r20m out=cdda_1b_r8km method=sum
r.resamp.stats cdda_2_r20m out=cdda_2_r8km method=sum
r.resamp.stats cdda_3_r20m out=cdda_3_r8km method=sum
r.resamp.stats cdda_4_r20m out=cdda_4_r8km method=sum
r.resamp.stats cdda_5_r20m out=cdda_5_r8km method=sum
r.resamp.stats cdda_6_r20m out=cdda_6_r8km method=sum

# Compute the availability coefficient based on these coefficients:
# IUCN Protected Areas Categories System:
# Ia Strict Nature Reserve              0%  
# Ib Wilderness Area                    10%              
# II National Park                      80% 
# III Natural Monument or Feature       10% 
# IV Habitat/Species Management Area    10% 
# V Protected Landscape/ Seascape       90% 
# VI Protected area with sustainable use of natural resources 95%
# Altimetry:
# < 500              100% 
# 500-1000           90%  
# 1000-2000          70%  
# > 2000             30%

r.mapcalc 'avalcoef = \
if(dtm_nonulls < 500, \
  1*( \
    0.0*cdda_1a_r8km+ \
    0.1*cdda_1b_r8km+ \
    0.8*cdda_2_r8km+ \
    0.1*cdda_3_r8km+ \
    0.1*cdda_4_r8km+ \
    0.9*cdda_5_r8km+ \
    0.95*cdda_6_r8km+ \
    1*(64000000-cdda_1a_r8km-cdda_1b_r8km-cdda_2_r8km-cdda_3_r8km-cdda_4_r8km-cdda_5_r8km-cdda_6_r8km) \
  )/64000000, \
  if(dtm_nonulls < 1000, \
    0.9*( \
    0.0*cdda_1a_r8km+ \
    0.1*cdda_1b_r8km+ \
    0.8*cdda_2_r8km+ \
    0.1*cdda_3_r8km+ \
    0.1*cdda_4_r8km+ \
    0.9*cdda_5_r8km+ \
    0.95*cdda_6_r8km+ \
    1*(64000000-cdda_1a_r8km-cdda_1b_r8km-cdda_2_r8km-cdda_3_r8km-cdda_4_r8km-cdda_5_r8km-cdda_6_r8km) \
  )/64000000, \
  if(dtm_nonulls < 2000, \
    0.7*( \
    0.0*cdda_1a_r8km+ \
    0.1*cdda_1b_r8km+ \
    0.8*cdda_2_r8km+ \
    0.1*cdda_3_r8km+ \
    0.1*cdda_4_r8km+ \
    0.9*cdda_5_r8km+ \
    0.95*cdda_6_r8km+ \
    1*(64000000-cdda_1a_r8km-cdda_1b_r8km-cdda_2_r8km-cdda_3_r8km-cdda_4_r8km-cdda_5_r8km-cdda_6_r8km) \
  )/64000000, \
    0.3*( \
    0.0*cdda_1a_r8km+ \
    0.1*cdda_1b_r8km+ \
    0.8*cdda_2_r8km+ \
    0.1*cdda_3_r8km+ \
    0.1*cdda_4_r8km+ \
    0.9*cdda_5_r8km+ \
    0.95*cdda_6_r8km+ \
    1*(64000000-cdda_1a_r8km-cdda_1b_r8km-cdda_2_r8km-cdda_3_r8km-cdda_4_r8km-cdda_5_r8km-cdda_6_r8km) \
  )/64000000 \
  )))'

# Export the map in a format readable by FFSM++ (a simple ASCII file)
r.out.ascii input=avalcoef output=avalcoef.grd
