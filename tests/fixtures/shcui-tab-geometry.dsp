declare name "SHCUI tabs and geometry";

full = checkbox("Full canvas [SHCUI:FullCanvas checkbox 0 0 100 100 80 150 220 255]");
edge = checkbox("Bottom right [SHCUI:Geometry checkbox 90 90 40 40 255 130 0 255]");
negative = checkbox("Top left [SHCUI:Geometry checkbox -10 -20 35 45 120 220 100 255]");
outside = checkbox("Outside [SHCUI:Geometry checkbox 100 10 20 20 255 0 0 255]");
invalid = checkbox("Invalid [SHCUI:Geometry checkbox 0 nope 50 50 255 0 0 255]");
zero = checkbox("Zero width [SHCUI:Geometry checkbox 0 0 0 50 255 0 0 255]");
tabs = par(i, 12, checkbox("Toggle %i [SHCUI:ScrollableTab_%i checkbox 0 0 100 100 100 190 180 255]")) :> _;
process = attach(0, full + edge + negative + outside + invalid + zero + tabs);
