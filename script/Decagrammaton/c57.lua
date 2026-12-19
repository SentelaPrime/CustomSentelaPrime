--Carta de regla: Pelea de Jefes KETHER (estilo Total Assault de Blue Archive)
--Un jugador controla a los 3 Kether; el otro es el atacante.
local s,id=GetID()

--Codigos de los Kether
local ID_KETHER_V=61           --"Kether Type V" (el primero)
local ID_KETHER_C=62           --"Kether Type C" (el segundo)
local ID_TYPE_E=63             --"Kether Type E" (el ultimo)

--Ajustes de balance
local DEF_RATIO=1.0            --DEF inicial de cada Kether = 100% de los LP de la fase (DEF y LP del jugador Kether van vinculados)
local LP_GAIN_RATIO=0.5        --LP que gana el atacante = 50% del ATK del Kether que sale del campo
local WIN_REASON_KETHER=0x60   --codigo de motivo de victoria (cualquier numero libre)
--Motivo con el que la regla destruye. Para diagnosticar, prueba tambien: REASON_EFFECT
local DESTROY_REASON=REASON_EFFECT|REASON_BATTLE
--Lanzar tambien EVENT_DESTROYED a mano (para efectos tipo "cuando es destruido").
--Si algun efecto se activa DOS veces, ponlo en false.
local RAISE_DESTROYED=true

--Cuanta DEF pierde Kether V cuando un efecto del oponente lo selecciona
local V_TARGET_DEF_LOSS=500

local boss=nil                 --jugador que controla a los Kether
local baseLP={[0]=8000,[1]=8000}
local phase=1                  --fase actual: 1, 2 o 3 (multiplica los LP del jugador Kether)
local pending=0                --dano (+) o curacion (-) al jugador Kether pendiente de pasar a la DEF
local syncing=false            --evita que la sincronizacion se llame a si misma

function s.initial_effect(c)
	aux.EnableExtraRules(c,s,s.ruleop)
end

function s.ketherfilter(c)
	return c:IsCode(ID_KETHER_V) or c:IsCode(ID_KETHER_C) or c:IsCode(ID_TYPE_E)
end
function s.waskether(c)
	return c:IsPreviousCodeOnField(ID_KETHER_V) or c:IsPreviousCodeOnField(ID_KETHER_C)
		or c:IsPreviousCodeOnField(ID_TYPE_E)
end
function s.typevfilter(c)
	return c:IsCode(ID_KETHER_V)
end

function s.ruleop(c)
	baseLP[0]=Duel.GetLP(0)
	baseLP[1]=Duel.GetLP(1)
	phase=1
	pending=0
	syncing=false
	boss=nil
	for p=0,1 do
		if Duel.IsExistingMatchingCard(s.ketherfilter,p,LOCATION_DECK|LOCATION_HAND|LOCATION_EXTRA,0,1,nil) then
			boss=p
		end
	end

	--1) DEF de los Kether = LP del jefe (x fase)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_SET_BASE_DEFENSE)
	e1:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e1:SetTarget(s.ketherfilter2)
	e1:SetValue(s.defval)
	Duel.RegisterEffect(e1,0)

	--2) Los Kether no pueden ser material de Fusion, Sincronia, Xyz, Link ni Ritual, ni ser tributados
	local codes={EFFECT_CANNOT_BE_FUSION_MATERIAL,EFFECT_CANNOT_BE_SYNCHRO_MATERIAL,
		EFFECT_CANNOT_BE_XYZ_MATERIAL,EFFECT_CANNOT_BE_LINK_MATERIAL,
		EFFECT_UNRELEASABLE_SUM,EFFECT_UNRELEASABLE_NONSUM}
	if EFFECT_CANNOT_BE_MATERIAL then table.insert(codes,EFFECT_CANNOT_BE_MATERIAL) end
	for _,code in ipairs(codes) do
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_FIELD)
		e2:SetCode(code)
		e2:SetTargetRange(LOCATION_MZONE|LOCATION_HAND|LOCATION_GRAVE,LOCATION_MZONE|LOCATION_HAND|LOCATION_GRAVE)
		e2:SetTarget(s.ketherfilter2)
		e2:SetValue(s.matval)
		Duel.RegisterEffect(e2,0)
	end

	--3) Ningun monstruo puede ser destruido por batalla (salvo por esta regla)
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_INDESTRUCTABLE_BATTLE)
	e3:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e3:SetValue(1)
	Duel.RegisterEffect(e3,0)

	--3b) Kether V y Kether C: no son afectados por cartas del oponente que no los seleccionen
	local e3b=Effect.CreateEffect(c)
	e3b:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3b:SetCode(EVENT_SPSUMMON_SUCCESS)
	e3b:SetOperation(s.immuneop)
	Duel.RegisterEffect(e3b,0)
	--3c) Si una carta del oponente selecciona a Kether V, su efecto pasa a "pierde 500 de DEF"
	local e3c=Effect.CreateEffect(c)
	e3c:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e3c:SetCode(EVENT_CHAINING)
	e3c:SetCondition(s.vtgcon)
	e3c:SetOperation(s.vtgop)
	Duel.RegisterEffect(e3c,0)

	--4) El dano de batalla entre 2 monstruos va a la DEF del monstruo de quien lo recibe (no a los LP)
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetCode(EVENT_PRE_BATTLE_DAMAGE)
	e4:SetCondition(s.btlcon)
	e4:SetOperation(s.btlop)
	Duel.RegisterEffect(e4,0)

	--5) Al final de cada turno: monstruos con 0 DEF se destruyen; si no, se destierran
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetCode(EVENT_PHASE+PHASE_END)
	e5:SetCountLimit(1)
	e5:SetOperation(s.endop)
	Duel.RegisterEffect(e5,0)

	--9) Todos los monstruos (salvo Link) se invocan en Posicion de Ataque
	if EFFECT_FORCE_SPSUMMON_POSITION then
		local e9=Effect.CreateEffect(c)
		e9:SetType(EFFECT_TYPE_FIELD)
		e9:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e9:SetCode(EFFECT_FORCE_SPSUMMON_POSITION)
		e9:SetTargetRange(1,1)
		e9:SetTarget(s.forcepostg)
		e9:SetValue(POS_FACEUP_ATTACK)
		Duel.RegisterEffect(e9,0)
	end
	--   Respaldo: si un monstruo igual entra en Defensa, la regla lo pasa a Ataque
	local e9b=Effect.CreateEffect(c)
	e9b:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e9b:SetCode(EVENT_SPSUMMON_SUCCESS)
	e9b:SetOperation(s.attackop)
	Duel.RegisterEffect(e9b,0)
	--   No se pueden Colocar boca abajo
	if EFFECT_CANNOT_MSET then
		local e9c=Effect.CreateEffect(c)
		e9c:SetType(EFFECT_TYPE_FIELD)
		e9c:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
		e9c:SetCode(EFFECT_CANNOT_MSET)
		e9c:SetTargetRange(1,1)
		Duel.RegisterEffect(e9c,0)
	end

	--10) Los monstruos (salvo Link) no pueden cambiar de posicion por si mismos;
	--    solo por el efecto de una carta (es decir, mientras hay una cadena resolviendose)
	local e10=Effect.CreateEffect(c)
	e10:SetType(EFFECT_TYPE_FIELD)
	e10:SetCode(EFFECT_CANNOT_CHANGE_POSITION)
	e10:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e10:SetTarget(s.nolinkfilter)
	e10:SetCondition(s.manualcon)
	Duel.RegisterEffect(e10,0)

	--11) Batalla con el mismo ATK: el de menor DEF es destruido por esa batalla
	local e11=Effect.CreateEffect(c)
	e11:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e11:SetCode(EVENT_BATTLED)
	e11:SetCondition(s.eqatkcon)
	e11:SetOperation(s.eqatkop)
	Duel.RegisterEffect(e11,0)

	if not boss then return end

	--6) LP del jugador Kether y DEF del Kether en campo van vinculados en ambos sentidos:
	--   el dano al jugador pasa a la DEF, la curacion sube la DEF, y los cambios de DEF mueven los LP
	local e6=Effect.CreateEffect(c)
	e6:SetType(EFFECT_TYPE_FIELD)
	e6:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e6:SetCode(EFFECT_CHANGE_DAMAGE)
	e6:SetTargetRange(1,0)
	e6:SetValue(s.lpdamval)
	Duel.RegisterEffect(e6,boss)
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e7:SetCode(EVENT_RECOVER)
	e7:SetCondition(s.recovercon)
	e7:SetOperation(s.recoverop)
	Duel.RegisterEffect(e7,0)
	local e7b=Effect.CreateEffect(c)
	e7b:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e7b:SetCode(EVENT_ADJUST)
	e7b:SetOperation(s.syncop)
	Duel.RegisterEffect(e7b,0)

	--7) Cuando un Kether sale del campo: siguiente fase, LP del Kether reiniciados y atacante gana LP
	local e8=Effect.CreateEffect(c)
	e8:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e8:SetCode(EVENT_LEAVE_FIELD)
	e8:SetCondition(s.leavecon)
	e8:SetOperation(s.leaveop)
	Duel.RegisterEffect(e8,0)

	--8) El jugador Kether empieza con "Kether Type V" en el campo
	local tc=Duel.GetFirstMatchingCard(s.typevfilter,boss,LOCATION_DECK|LOCATION_HAND|LOCATION_EXTRA,0,nil)
	if tc then
		Duel.SpecialSummon(tc,0,boss,boss,true,true,POS_FACEUP_ATTACK)
		if tc:IsLocation(LOCATION_MZONE) then s.applyimmune(c,tc) end
	end
end

--Filtros y valores
function s.ketherfilter2(e,c)
	return s.ketherfilter(c)
end
function s.defval(e,c)
	--La DEF escala con la fase: igual a los LP de la fase actual (8000, 16000, 24000 con 8000 LP)
	local p=c:GetControler()
	local mult=1
	if p==boss then mult=phase end
	return math.floor(baseLP[p]*mult*DEF_RATIO)
end
function s.matval(e,c,sumtype,tp)
	return 1
end

--Kether V y Kether C: inmunes a efectos del oponente que no los seleccionen
function s.protectfilter(c)
	return c:IsCode(ID_KETHER_V) or c:IsCode(ID_KETHER_C)
end
function s.applyimmune(rc,tc)
	if tc:GetFlagEffect(id)>0 then return end
	tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
	local e1=Effect.CreateEffect(rc)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE+EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_IMMUNE_EFFECT)
	e1:SetRange(LOCATION_MZONE)
	e1:SetValue(s.protval)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
end
function s.immuneop(e,tp,eg,ep,ev,re,r,rp)
	for tc in eg:Iter() do
		if tc:IsFaceup() and s.protectfilter(tc) then
			s.applyimmune(e:GetHandler(),tc)
		end
	end
end
--true si el efecto "te" (que esta en la cadena) selecciona a la carta c
function s.targets(te,c)
	for i=1,Duel.GetCurrentChain() do
		if Duel.GetChainInfo(i,CHAININFO_TRIGGERING_EFFECT)==te then
			local g=Duel.GetChainInfo(i,CHAININFO_TARGET_CARDS)
			return g~=nil and g:IsContains(c)
		end
	end
	return false
end
function s.protval(e,te)
	local c=e:GetHandler()
	if te:GetOwnerPlayer()==c:GetControler() then return false end
	if te:GetHandler():IsCode(id) then return false end --los efectos de esta regla si lo afectan
	return not s.targets(te,c)
end

--Si una carta del oponente selecciona a Kether V: su efecto pasa a "pierde 500 de DEF"
function s.vfilter(c)
	return c:IsFaceup() and c:IsCode(ID_KETHER_V) and c:IsLocation(LOCATION_MZONE) and c:IsControler(boss)
end
function s.vtgcon(e,tp,eg,ep,ev,re,r,rp)
	if boss==nil or rp~=1-boss or not re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) then return false end
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
	return g~=nil and g:IsExists(s.vfilter,1,nil)
end
function s.vtgop(e,tp,eg,ep,ev,re,r,rp)
	local rc=e:GetHandler()
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS):Filter(s.vfilter,nil)
	local tc=g:GetFirst()
	Duel.Hint(HINT_CARD,0,id)
	Duel.ChangeChainOperation(ev,function()
		if tc:IsFaceup() and tc:IsLocation(LOCATION_MZONE) then
			s.reducedef(rc,tc,V_TARGET_DEF_LOSS)
		end
	end)
end

--Dano a la DEF (un "golpe" de vida)
function s.reducedef(c,tc,val)
	local prev=tc:GetDefense()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(-val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	--true si su DEF quedo en 0 por este dano
	--DEF original 0 (o "?"): cualquier dano que reciba lo deja en 0 y cuenta como golpe letal
	return val>0 and tc:GetDefense()<=0 and (prev>0 or tc:GetBaseDefense()<=0)
end
--Destruccion "tratada como destruccion por batalla"
function s.battledestroy(g,e)
	local ct=Duel.Destroy(g,DESTROY_REASON)
	--El motor solo lanza EVENT_BATTLE_DESTROYED en una batalla real: lo lanzamos a mano
	if ct>0 and e then
		local og=Duel.GetOperatedGroup():Filter(Card.IsLocation,nil,LOCATION_GRAVE)
		local r=REASON_BATTLE|REASON_DESTROY
		for tc in og:Iter() do
			Duel.RaiseSingleEvent(tc,EVENT_BATTLE_DESTROYED,e,r,e:GetOwnerPlayer(),tc:GetPreviousControler(),0)
			if RAISE_DESTROYED then
				Duel.RaiseSingleEvent(tc,EVENT_DESTROYED,e,tc:GetReason(),tc:GetReasonPlayer(),tc:GetPreviousControler(),0)
			end
		end
		if #og>0 then
			Duel.RaiseEvent(og,EVENT_BATTLE_DESTROYED,e,r,e:GetOwnerPlayer(),0,0)
			if RAISE_DESTROYED then
				Duel.RaiseEvent(og,EVENT_DESTROYED,e,REASON_BATTLE|REASON_DESTROY,e:GetOwnerPlayer(),0,0)
			end
		end
	end
	return ct
end

--Batalla entre 2 monstruos
function s.btlcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.GetAttackTarget()~=nil and ev>0
end
function s.btlop(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	local d=Duel.GetAttackTarget()
	local mon=nil
	if a and a:IsControler(ep) then mon=a elseif d and d:IsControler(ep) then mon=d end
	Duel.ChangeBattleDamage(ep,0)
	if mon and mon:IsFaceup() and mon:IsLocation(LOCATION_MZONE) and not mon:IsType(TYPE_LINK) then
		if s.reducedef(e:GetHandler(),mon,ev) then
			s.battledestroy(mon,e)
		end
	end
end

--Fin de turno
function s.zerodef(c)
	return c:IsFaceup() and not c:IsType(TYPE_LINK) and c:GetBaseDefense()>0 and c:GetDefense()<=0
end
--Monstruos con DEF original 0 que siguen en 0: vuelven al lugar desde donde fueron invocados
function s.zerobase(c)
	return c:IsFaceup() and not c:IsType(TYPE_LINK) and c:GetBaseDefense()<=0 and c:GetDefense()<=0
end
function s.returnmon(g)
	for tc in g:Iter() do
		local loc=tc:GetSummonLocation()
		if loc==LOCATION_DECK then
			Duel.SendtoDeck(tc,nil,SEQ_DECKSHUFFLE,REASON_RULE)
		elseif loc==LOCATION_EXTRA then
			Duel.SendtoDeck(tc,nil,SEQ_DECKTOP,REASON_RULE)
		elseif loc==LOCATION_GRAVE then
			Duel.SendtoGrave(tc,REASON_RULE)
		elseif loc==LOCATION_REMOVED then
			Duel.Remove(tc,POS_FACEUP,REASON_RULE)
		else
			Duel.SendtoHand(tc,nil,REASON_RULE)
		end
	end
end
function s.endop(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetMatchingGroup(s.zerodef,0,LOCATION_MZONE,LOCATION_MZONE,nil)
	local rg=Duel.GetMatchingGroup(s.zerobase,0,LOCATION_MZONE,LOCATION_MZONE,nil)
	if #g==0 and #rg==0 then return end
	Duel.Hint(HINT_CARD,0,id)
	if #g>0 then
		s.battledestroy(g,e)
		local sg=g:Filter(Card.IsLocation,nil,LOCATION_MZONE)
		if #sg>0 then
			Duel.Remove(sg,POS_FACEUP,REASON_RULE)
		end
	end
	if #rg>0 then s.returnmon(rg) end
end

--Posicion de Ataque obligatoria
function s.nolinkfilter(e,c)
	return not c:IsType(TYPE_LINK)
end
function s.forcepostg(e,c,sump,sumtype,sumpos,targetp,se)
	return not c:IsType(TYPE_LINK)
end
local allowpos=false
function s.defpos(c)
	return c:IsLocation(LOCATION_MZONE) and c:IsDefensePos() and not c:IsType(TYPE_LINK)
end
function s.attackop(e,tp,eg,ep,ev,re,r,rp)
	local g=eg:Filter(s.defpos,nil)
	if #g>0 then
		allowpos=true
		Duel.ChangePosition(g,POS_FACEUP_ATTACK)
		allowpos=false
	end
end
function s.manualcon(e)
	return Duel.GetCurrentChain()==0 and not allowpos
end

--Batalla con el mismo ATK
function s.eqatkcon(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	local d=Duel.GetAttackTarget()
	if not a or not d then return false end
	if a:IsType(TYPE_LINK) or d:IsType(TYPE_LINK) then return false end
	if not (a:IsLocation(LOCATION_MZONE) and d:IsLocation(LOCATION_MZONE)) then return false end
	return d:IsAttackPos() and a:GetAttack()==d:GetAttack() and a:GetDefense()~=d:GetDefense()
end
function s.eqatkop(e,tp,eg,ep,ev,re,r,rp)
	local a=Duel.GetAttacker()
	local d=Duel.GetAttackTarget()
	if not a or not d then return end
	local lo=(a:GetDefense()<d:GetDefense()) and a or d
	Duel.Hint(HINT_CARD,0,id)
	s.battledestroy(lo,e)
end

--LP del jugador Kether <-> DEF del Kether en campo
function s.bosskether(c)
	return c:IsFaceup() and s.ketherfilter(c)
end
function s.getkether()
	return Duel.GetFirstMatchingCard(s.bosskether,boss,LOCATION_MZONE,0,nil)
end
--Cuando el jugador Kether recibe dano con un Kether en campo, el dano pasa a la DEF (no a los LP)
function s.lpdamval(e,re,val,r,rp,rc)
	if s.getkether() then
		pending=pending+val
		return 0
	end
	return val
end
--Si el jugador Kether se cura, esa cantidad sube la DEF del Kether
function s.recovercon(e,tp,eg,ep,ev,re,r,rp)
	return boss~=nil and ep==boss and not syncing and s.getkether()~=nil
end
function s.recoverop(e,tp,eg,ep,ev,re,r,rp)
	pending=pending-ev
end
function s.adddef(c,tc,val)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
end
--Sincroniza: aplica dano/curacion pendiente a la DEF y deja LP = DEF del Kether (minimo 1)
function s.syncop(e,tp,eg,ep,ev,re,r,rp)
	if boss==nil or syncing then return end
	local kc=s.getkether()
	if not kc then
		pending=0
		return
	end
	syncing=true
	local c=e:GetHandler()
	if pending>0 then
		local d=pending
		pending=0
		s.reducedef(c,kc,d)
	elseif pending<0 then
		local d=-pending
		pending=0
		s.adddef(c,kc,d)
	end
	local def=kc:GetDefense()
	if def<=0 then
		--DEF 0: el Kether muere (tratado como destruccion por batalla)
		Duel.Hint(HINT_CARD,0,id)
		s.battledestroy(kc,e)
	elseif Duel.GetLP(boss)~=def then
		Duel.SetLP(boss,def)
	end
	syncing=false
end

--Un Kether sale del campo
function s.leftfilter(c)
	return c:IsPreviousLocation(LOCATION_MZONE) and c:IsPreviousPosition(POS_FACEUP)
		and c:IsPreviousControler(boss) and s.waskether(c)
end
function s.leavecon(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.leftfilter,1,nil)
end
function s.leaveop(e,tp,eg,ep,ev,re,r,rp)
	for tc in eg:Filter(s.leftfilter,nil):Iter() do
		--El ultimo Kether cae: el atacante gana
		if tc:IsPreviousCodeOnField(ID_TYPE_E) then
			Duel.Win(1-boss,WIN_REASON_KETHER)
			return
		end
		local atk=math.max(tc:GetPreviousAttackOnField(),0)
		phase=phase+1
		Duel.SetLP(boss,baseLP[boss]*phase)
		local gain=math.floor(atk*LP_GAIN_RATIO)
		if gain>0 then
			Duel.Recover(1-boss,gain,REASON_EFFECT)
		end
	end
end