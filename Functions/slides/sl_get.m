function z = sl_get(r, cols, name)
% SL_GET  Responses of one variable, draws x horizons, from an array returned by sl_irfs.
z = r(:, :, strcmp(cols, name));
end
