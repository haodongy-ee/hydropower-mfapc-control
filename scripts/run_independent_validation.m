function run_independent_validation(variant)
% Verify the preregistered files before running an independent controller arm.
assert(strcmp(version('-release'),'2023a'),'Requires R2023a.');
assert(ismember(string(variant),["mfac","mfapc","mpc23"]));
root=fileparts(fileparts(mfilename('fullpath')));
manifest=jsondecode(fileread(fullfile(root,'results', ...
    'independent_n50_seed3501_manifest.json')));
for k=1:numel(manifest.Files)
    item=manifest.Files(k); f=fopen(fullfile(root,item.Path),'rb');
    assert(f~=-1); bytes=fread(f,inf,'*uint8'); fclose(f);
    md=java.security.MessageDigest.getInstance('SHA-256');
    md.update(typecast(bytes,'int8'));
    hash=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
    assert(strcmp(hash,item.SHA256),'Frozen study file changed: %s',item.Path);
end
run_mpc_robustness_tests('independent',variant,manifest.SampleCount,manifest.Seed);
end
