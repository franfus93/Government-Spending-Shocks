function sl_set_seed(seed)
% SL_SET_SEED  Seed the random number generators (MATLAB and GNU Octave).
try
    rng(seed);
catch
    randn('state', seed); %#ok<RAND>
    rand('state', seed);  %#ok<RAND>
end
end
