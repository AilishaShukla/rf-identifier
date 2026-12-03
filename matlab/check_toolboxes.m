%CHECK_TOOLBOXES Report the MATLAB release and the toolboxes this project needs.

if exist('isMATLABReleaseOlderThan') == 0 || isMATLABReleaseOlderThan("R2020b")
    fprintf('MATLAB %s: TOO OLD, R2020b or newer is required.\n', version('-release'));
else
    fprintf('MATLAB %s: OK\n', version('-release'));
end

needed = {
    'Signal Processing Toolbox', 'Signal_Toolbox',        'now: spectrogram, pwelch, hann'
    'Communications Toolbox',    'Communication_Toolbox', 'weeks 2-3: pskmod, fskmod, channel models'
};

v = ver;
installedNames = {v.Name};
for i = 1:size(needed, 1)
    installed = any(strcmp(installedNames, needed{i, 1}));
    licensed  = license('test', needed{i, 2});
    if installed && licensed
        status = 'OK';
    elseif installed
        status = 'installed, NO LICENSE';
    else
        status = 'MISSING';
    end
    fprintf('%-28s %-22s (%s)\n', needed{i, 1}, status, needed{i, 3});
end
