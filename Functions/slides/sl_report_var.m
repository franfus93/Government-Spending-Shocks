function sl_report_var(tag, r, cols, name)
% SL_REPORT_VAR  sl_report for the variable name, if it is in the model (cols); otherwise nothing.
if any(strcmp(cols, name)), sl_report(tag, sl_get(r, cols, name)); end
end
