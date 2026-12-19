--Decagrammaton Sweeper
local s,id=GetID()

local COUNTER_CC=0x1999         --Contador "Crowd Control" (debe coincidir con tus otras cartas y strings.conf)

function s.initial_effect(c)
	--Solo puede ser Invocada por el efecto de una carta "Decagrammaton"
	local e0=Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_SINGLE)
	e0:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0:SetCode(EFFECT_SPSUMMON_CONDITION)
	e0:SetValue(s.splimit)
	c:RegisterEffect(e0)
	local e0b=Effect.CreateEffect(c)
	e0b:SetType(EFFECT_TYPE_SINGLE)
	e0b:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE)
	e0b:SetCode(EFFECT_CANNOT_SUMMON)
	c:RegisterEffect(e0b)
	local e0c=e0b:Clone()
	e0c:SetCode(EFFECT_CANNOT_MSET)
	c:RegisterEffect(e0c)

	--Cuando es Invocada: cambiala a Posicion de Defensa
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetTarget(s.deftg)
	e1:SetOperation(s.defop)
	c:RegisterEffect(e1)

	--Si controlas "Kether Type E": no es afectada por efectos del oponente
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetCode(EFFECT_IMMUNE_EFFECT)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCondition(s.ctrlcon)
	e2:SetValue(s.immval)
	c:RegisterEffect(e2)
	--...el oponente no puede seleccionarla con efectos
	local e3=Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e3:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCondition(s.ctrlcon)
	e3:SetValue(s.tgval)
	c:RegisterEffect(e3)
	--...ni para ataques
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD)
	e4:SetCode(EFFECT_CANNOT_SELECT_BATTLE_TARGET)
	e4:SetRange(LOCATION_MZONE)
	e4:SetTargetRange(0,LOCATION_MZONE)
	e4:SetCondition(s.ctrlcon)
	e4:SetValue(s.atklimit)
	c:RegisterEffect(e4)

	--Al principio de cada turno: duplica el ATK de esta carta
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetCode(EVENT_PHASE_START+PHASE_DRAW)
	e5:SetRange(LOCATION_MZONE)
	e5:SetOperation(s.atkop)
	c:RegisterEffect(e5)

	--Al final de tu turno: si "Kether Type E" no tiene contadores CC, cambiala a Posicion de Ataque
	local e6=Effect.CreateEffect(c)
	e6:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e6:SetCode(EVENT_PHASE+PHASE_END)
	e6:SetRange(LOCATION_MZONE)
	e6:SetCountLimit(1)
	e6:SetCondition(s.poscon)
	e6:SetOperation(s.posop)
	c:RegisterEffect(e6)

	--En el turno en que cambia a Posicion de Ataque, no puede declarar ataques
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e7:SetCode(EVENT_CHANGE_POS)
	e7:SetCondition(s.cpcon)
	e7:SetOperation(s.cpop)
	c:RegisterEffect(e7)

	--Cuando entra en batalla: se destruye; el monstruo pierde DEF igual a su ATK; si llega a 0, se destruye
	local e8=Effect.CreateEffect(c)
	e8:SetCategory(CATEGORY_DESTROY+CATEGORY_DEFCHANGE)
	e8:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e8:SetCode(EVENT_BATTLE_CONFIRM)
	e8:SetCondition(s.btlcon)
	e8:SetTarget(s.btltg)
	e8:SetOperation(s.btlop)
	c:RegisterEffect(e8)
end
s.listed_names={63}
s.listed_series={0x897}

--Condicion de Invocacion
function s.splimit(e,se,sp,st)
	return se and se:GetHandler():IsSetCard(0x897)
end

--Invocada: Defensa
function s.deftg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_POSITION,e:GetHandler(),1,0,0)
end
function s.defop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsRelateToEffect(e) and c:IsFaceup() and c:IsAttackPos() then
		Duel.ChangePosition(c,POS_FACEUP_DEFENSE)
	end
end

--"Kether Type E" que controlas
function s.typeefilter(c)
	return c:IsFaceup() and c:IsCode(63)
end
function s.ctrlcon(e)
	return Duel.IsExistingMatchingCard(s.typeefilter,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil)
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

--Duplicar ATK al principio de cada turno
function s.atkop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if c:IsFaceup() then
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetCode(EFFECT_UPDATE_ATTACK)
		e1:SetValue(c:GetAttack())
		e1:SetReset(RESET_EVENT|RESETS_STANDARD)
		c:RegisterEffect(e1)
	end
end

--Final de tu turno: a Ataque si ningun "Kether Type E" tiene contadores CC
function s.typeecc(c)
	return c:IsFaceup() and c:IsCode(63) and c:GetCounter(COUNTER_CC)>0
end
function s.poscon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return Duel.IsTurnPlayer(tp) and c:IsFaceup() and c:IsDefensePos()
		and not Duel.IsExistingMatchingCard(s.typeecc,tp,LOCATION_MZONE,0,1,nil)
end
function s.posop(e,tp,eg,ep,ev,re,r,rp)
	Duel.Hint(HINT_CARD,0,id)
	Duel.ChangePosition(e:GetHandler(),POS_FACEUP_ATTACK)
end

--Cambio a Ataque: no puede declarar ataques ese turno
function s.cpcon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return c:IsPreviousPosition(POS_DEFENSE) and c:IsAttackPos()
end
function s.cpop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END)
	c:RegisterEffect(e1)
end

--Batalla
function s.btlcon(e,tp,eg,ep,ev,re,r,rp)
	local bc=e:GetHandler():GetBattleTarget()
	return bc~=nil and bc:IsMonster()
end
function s.btltg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	local c=e:GetHandler()
	local bc=c:GetBattleTarget()
	Duel.SetOperationInfo(0,CATEGORY_DESTROY,c,1,0,0)
	if bc then Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,bc,1,0,0) end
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
	return prev>0 and tc:GetDefense()==0
end
function s.btlop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local bc=c:GetBattleTarget()
	local atk=math.max(c:GetAttack(),0)
	if not c:IsRelateToEffect(e) then return end
	if Duel.Destroy(c,REASON_EFFECT)>0 and bc and bc:IsRelateToBattle() and bc:IsFaceup()
		and bc:IsLocation(LOCATION_MZONE) and not bc:IsImmuneToEffect(e) then
		Duel.BreakEffect()
		if s.reducedef(c,bc,atk) then
			Duel.BreakEffect()
			Duel.Destroy(bc,REASON_EFFECT)
		end
	end
end
