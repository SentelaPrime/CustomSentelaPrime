--Torret del Laburo yiaaaaa
local s,id=GetID()

local COUNTER_CC=0x1999    --Contador "Crowd Control" (debe coincidir con el de la otra carta y strings.conf)

function s.initial_effect(c)
	--No puede ser Invocada de Modo Normal ni Colocada
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_CANNOT_SUMMON)
	c:RegisterEffect(e0)
	local e0b=e0:Clone()
	e0b:SetCode(EFFECT_CANNOT_MSET)
	c:RegisterEffect(e0b)

	--Si controlas "Kether Type C": no es afectada por efectos del oponente
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetCode(EFFECT_IMMUNE_EFFECT)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(s.ctrlcon)
	e1:SetValue(s.immval)
	c:RegisterEffect(e1)
	--...el oponente no puede seleccionarla con efectos
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCondition(s.ctrlcon)
	e2:SetValue(s.tgval)
	c:RegisterEffect(e2)
	--...ni para ataques
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_FIELD)
	e3:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e3:SetRange(LOCATION_MZONE)
	e3:SetTargetRange(0,LOCATION_MZONE)
	e3:SetCondition(s.ctrlcon)
	e3:SetValue(s.atklimit)
	c:RegisterEffect(e3)
	--...esta carta no puede declarar un ataque
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_SINGLE)
	e4:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e4:SetCondition(s.ctrlcon)
	c:RegisterEffect(e4)
	--...si "Kether Type C" deja el campo, envia esta carta al Cementerio
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetCode(EVENT_LEAVE_FIELD)
	e5:SetRange(LOCATION_MZONE)
	e5:SetCondition(s.gycon)
	e5:SetOperation(s.gyop)
	c:RegisterEffect(e5)

	--Una vez por turno (Rapido): mover esta carta a otra Zona de Monstruo Principal
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,0))
	e6:SetType(EFFECT_TYPE_QUICK_O)
	e6:SetCode(EVENT_FREE_CHAIN)
	e6:SetRange(LOCATION_MZONE)
	e6:SetCountLimit(1)
	e6:SetTarget(s.movetg)
	e6:SetOperation(s.moveop)
	c:RegisterEffect(e6)

	--Una vez por turno: -500 DEF a los monstruos del oponente en esta columna
	local e7=Effect.CreateEffect(c)
	e7:SetDescription(aux.Stringid(id,1))
	e7:SetCategory(CATEGORY_DEFCHANGE+CATEGORY_DESTROY)
	e7:SetType(EFFECT_TYPE_IGNITION)
	e7:SetRange(LOCATION_MZONE)
	e7:SetCountLimit(1)
	e7:SetTarget(s.coltg)
	e7:SetOperation(s.colop)
	c:RegisterEffect(e7)

	--Si "Kether Type C" tiene 3 o mas contadores CC: esta carta no puede activar sus efectos
	local e8=Effect.CreateEffect(c)
	e8:SetType(EFFECT_TYPE_FIELD)
	e8:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	e8:SetCode(EFFECT_CANNOT_ACTIVATE)
	e8:SetRange(LOCATION_MZONE)
	e8:SetTargetRange(1,0)
	e8:SetCondition(s.cc3con)
	e8:SetValue(s.actlimit)
	c:RegisterEffect(e8)
end
s.listed_names={62}

--"Kether Type C" que controlas
function s.typecfilter(c)
	return c:IsFaceup() and c:IsCode(62)
end
function s.ctrlcon(e)
	return Duel.IsExistingMatchingCard(s.typecfilter,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil)
end
function s.immval(e,te)
	return te:GetOwnerPlayer()~=e:GetHandlerPlayer()
end
function s.tgval(e,re,rp)
	return rp~=e:GetHandlerPlayer()
end
function s.atklimit(e,c)
	return c==e:GetHandler()
end

--Type C deja el campo -> esta carta al Cementerio
function s.cfilter(c,tp)
	return c:IsPreviousLocation(LOCATION_MZONE) and c:IsPreviousPosition(POS_FACEUP)
		and c:IsPreviousControler(tp) and c:IsPreviousCodeOnField(62)
end
function s.gycon(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.cfilter,1,nil,tp)
end
function s.gyop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_CARD,0,id)
	Duel.SendtoGrave(e:GetHandler(),REASON_EFFECT)
end

--Mover a otra Zona de Monstruo Principal
function s.freemask(tp)
	local mask=0
	for i=0,4 do
		if Duel.CheckLocation(tp,LOCATION_MZONE,i) then mask=mask|(1<<i) end
	end
	return mask
end
function s.movetg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:GetSequence()<5 and s.freemask(tp)~=0 end
end
function s.moveop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if not c:IsRelateToEffect(e) or c:IsControler(1-tp) or c:GetSequence()>4 then return end
	local mask=s.freemask(tp)
	if mask==0 then return end
	local zone=Duel.SelectFieldZone(tp,1,LOCATION_MZONE,0,~mask)
	for i=0,4 do
		if zone&(1<<i)~=0 then
			Duel.MoveSequence(c,i)
			break
		end
	end
end

--Columna: -500 DEF y destruccion si queda en 0
function s.defilter(c,tp)
	return c:IsControler(1-tp) and c:IsLocation(LOCATION_MZONE) and c:IsFaceup() and c:GetDefense()>0
end
function s.coltg(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:GetColumnGroup():IsExists(s.defilter,1,nil,tp) end
	local g=c:GetColumnGroup():Filter(s.defilter,nil,tp)
	Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,g,#g,0,-500)
end
function s.reducedef(c,tc,val)
	local prev=tc:GetDefense()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(-val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	--true si su DEF quedo en 0 por este efecto
	--DEF original 0 (o "?"): cualquier dano que reciba lo deja en 0 y cuenta como golpe letal
	return val>0 and tc:GetDefense()<=0 and (prev>0 or tc:GetBaseDefense()<=0)
end
function s.colop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsFacedown() or not c:IsRelateToEffect(e) then return end
	local g=c:GetColumnGroup():Filter(s.defilter,nil,tp)
	local dg=Group.CreateGroup()
	for tc in g:Iter() do
		if not tc:IsImmuneToEffect(e) and s.reducedef(c,tc,500) then
			dg:AddCard(tc)
		end
	end
	if #dg>0 then
		Duel.BreakEffect()
		Duel.Destroy(dg,REASON_EFFECT)
	end
end

--Bloqueo por contadores CC en "Kether Type C"
function s.cc3filter(c)
	return c:IsFaceup() and c:IsCode(62) and c:GetCounter(COUNTER_CC)>=3
end
function s.cc3con(e)
	return Duel.IsExistingMatchingCard(s.cc3filter,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil)
end
function s.actlimit(e,re,tp)
	return re:GetHandler()==e:GetHandler()
end