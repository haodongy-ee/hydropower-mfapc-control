function cases=independent_validation_design(n,seed)
% IID validation, separate from previous stratified development samples.
stream=RandStream('mt19937ar','Seed',seed);
CaseID=reshape("mc_"+compose('%03d',(1:n).'),[],1);
Category=repmat("iid_joint_uncertainty",n,1);
Description=repmat("Frozen independent IID validation",n,1);
profiles=["low","nominal","high"];
Profile=reshape(profiles(1+floor(3*rand(stream,n,1))),[],1);
ActuatorGainScale=.8+.4*rand(stream,n,1);
ActuatorTimeConstant=.056+.028*rand(stream,n,1);
NoiseStd=.005*rand(stream,n,1);
NoiseSeed=10000+seed*1000+(1:n).';
LoadPowerMW=1.5+4.5*rand(stream,n,1);
LoadInitialState=repmat("open",n,1);
LoadInitialState(rand(stream,n,1)<.5)="closed";
LoadSwitchTime=30*ones(n,1);
RateLimit=.05+.05*rand(stream,n,1);
MeasurementDelay=.05*rand(stream,n,1);
cases=table(CaseID,Category,Description,Profile,ActuatorGainScale, ...
    ActuatorTimeConstant,NoiseStd,NoiseSeed,LoadPowerMW,LoadInitialState, ...
    LoadSwitchTime,RateLimit,MeasurementDelay);
end
