// --- -[ext_0x0+(DockStaging) dock_setAllowsFilteredLuma:] types=v20@0:8c16 addr=0x10007c85c ---
// Address: 0x10007c85c
// Namespace: Global
// Name: FUN_10007c85c
// Signature: undefined FUN_10007c85c(void)


void FUN_10007c85c(undefined8 param_1,undefined8 param_2,char param_3)

{
  char cVar1;
  
  cVar1 = _objc_opt_respondsToSelector(param_1,"setAllowsFilteredLuma:");
  if (cVar1 != '\0') {
                    /* WARNING: Could not recover jumptable at 0x00010007c893. Too many branches */
                    /* WARNING: Treating indirect jump as call */
    (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"setAllowsFilteredLuma:",(int)param_3);
    return;
  }
  return;
}



// --- -[ext_0x0+(DockStaging) dock_allowsFilteredLuma] types=c16@0:8 addr=0x10007c8a4 ---
// Address: 0x10007c8a4
// Namespace: Global
// Name: FUN_10007c8a4
// Signature: undefined FUN_10007c8a4(void)


undefined8 FUN_10007c8a4(undefined8 param_1)

{
  char cVar1;
  undefined8 uVar2;
  
  cVar1 = _objc_opt_respondsToSelector(param_1,"allowsFilteredLuma");
  if (cVar1 != '\0') {
                    /* WARNING: Could not recover jumptable at 0x00010007c8cb. Too many branches */
                    /* WARNING: Treating indirect jump as call */
    uVar2 = (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"allowsFilteredLuma");
    return uVar2;
  }
  return 0;
}



// --- -[ext_0x0+(ECModalEventDelegate) setMaterialControl:appearance:] types=v32@0:8Q16Q24 addr=0x10014c9e5 ---
// Address: 0x10014c9e5
// Namespace: Global
// Name: FUN_10014c9e5
// Signature: undefined FUN_10014c9e5(void)


void FUN_10014c9e5(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  undefined *puVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined8 local_30;
  
  local_30 = 0;
  uVar2 = FUN_10014c616(param_3,param_4,&local_30);
  uVar3 = (*(code *)PTR__objc_retain_1003f1190)(local_30);
  puVar1 = PTR__objc_msgSend_1003f1148;
  (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"setBackgroundColor:",uVar2);
  (*(code *)puVar1)(param_1,"setCompositingFilter:",uVar3);
  (*(code *)PTR__objc_release_1003f1188)(uVar3);
  return;
}



// --- -[ext_0x0+(ECModalEventDelegate) setMaterialBorderControl:appearance:] types=v32@0:8Q16Q24 addr=0x10014ca5b ---
// Address: 0x10014ca5b
// Namespace: Global
// Name: FUN_10014ca5b
// Signature: undefined FUN_10014ca5b(void)


void FUN_10014ca5b(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  undefined *puVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined8 local_30;
  
  local_30 = 0;
  uVar2 = FUN_10014c616(param_3,param_4,&local_30);
  uVar3 = (*(code *)PTR__objc_retain_1003f1190)(local_30);
  puVar1 = PTR__objc_msgSend_1003f1148;
  (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"setBorderColor:",uVar2);
  (*(code *)puVar1)(param_1,"setCompositingFilter:",uVar3);
  (*(code *)PTR__objc_release_1003f1188)(uVar3);
  return;
}



// --- -[ext_0x0+(ECModalEventDelegate) setImageMaterialControl:appearance:] types=v32@0:8Q16Q24 addr=0x10014cad1 ---
// Address: 0x10014cad1
// Namespace: Global
// Name: FUN_10014cad1
// Signature: undefined FUN_10014cad1(void)


void FUN_10014cad1(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  undefined *puVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined8 uVar4;
  undefined8 local_50;
  undefined8 local_48;
  undefined8 local_40;
  long local_38;
  
  local_38 = *(long *)PTR____stack_chk_guard_1003f02c8;
  local_50 = 0;
  uVar2 = FUN_10014c616(param_3,param_4,&local_50);
  uVar2 = _objc_retainAutoreleasedReturnValue(uVar2);
  local_48 = uVar2;
  uVar3 = (*(code *)PTR__objc_retain_1003f1190)(local_50);
  puVar1 = PTR__objc_msgSend_1003f1148;
  (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"setCompositingFilter:",uVar3);
  uVar4 = (*(code *)puVar1)(PTR__OBJC_CLASS___CAFilter_1003efe18,"filterWithType:",
                            *(undefined8 *)PTR__kCAFilterColorAdd_1003eff10);
  uVar4 = _objc_retainAutoreleasedReturnValue(uVar4);
  (*(code *)puVar1)(uVar4,"setValue:forKey:",uVar2,&cf_inputColor);
  local_40 = uVar4;
  uVar2 = (*(code *)puVar1)(PTR__OBJC_CLASS___NSArray_1003f1888,"arrayWithObjects:count:",&local_40,
                            1);
  uVar2 = _objc_retainAutoreleasedReturnValue(uVar2);
  (*(code *)puVar1)(param_1,"setFilters:",uVar2);
  puVar1 = PTR__objc_release_1003f1188;
  (*(code *)PTR__objc_release_1003f1188)(uVar2);
  (*(code *)puVar1)(uVar4);
  (*(code *)puVar1)(uVar3);
  (*(code *)puVar1)(local_48);
  if (*(long *)PTR____stack_chk_guard_1003f02c8 == local_38) {
    return;
  }
                    /* WARNING: Subroutine does not return */
  ___stack_chk_fail();
}



// --- -[ext_0x0+(ECModalEventDelegate) imageFromLayerWithScaleFactor:] types=@24@0:8d16 addr=0x10011663f ---
// Address: 0x10011663f
// Namespace: Global
// Name: FUN_10011663f
// Signature: undefined FUN_10011663f(void)


void FUN_10011663f(double param_1,ID param_2)

{
  ulong uVar1;
  ulong uVar2;
  undefined8 uVar3;
  undefined local_40 [16];
  double local_30;
  double local_28;
  double local_20;
  
  local_20 = param_1;
  _objc_msgSend_stret(local_40,param_2,"bounds");
  uVar1 = (ulong)(local_30 * local_20);
  uVar2 = (ulong)(local_28 * local_20);
  uVar3 = FUN_100010f6d((long)uVar1 >> 0x3f & (long)(local_30 * local_20 - 9.223372036854776e+18) |
                        uVar1,(long)uVar2 >> 0x3f &
                              (long)(local_28 * local_20 - 9.223372036854776e+18) | uVar2,0);
  uVar3 = _objc_retainAutoreleasedReturnValue(uVar3);
  _objc_autoreleaseReturnValue(uVar3);
  return;
}



// --- -[ext_0x0+(ECModalEventDelegate) eventDelegate] types=@16@0:8 addr=0x100020e66 ---
// Address: 0x100020e66
// Namespace: Global
// Name: FUN_100020e66
// Signature: undefined FUN_100020e66(void)


void FUN_100020e66(undefined8 param_1)

{
  _objc_getAssociatedObject(param_1,FUN_100090267);
  return;
}



// --- -[ext_0x0+(ECModalEventDelegate) setEventDelegate:] types=v24@0:8@16 addr=0x10009026d ---
// Address: 0x10009026d
// Namespace: Global
// Name: FUN_10009026d
// Signature: undefined FUN_10009026d(void)


void FUN_10009026d(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  _objc_setAssociatedObject(param_1,FUN_100090267,param_3,0);
  return;
}



// --- -[ext_0x0+(LPLayoutArrayExtension) insertObject:afterObjectIdenticalTo:] types=v32@0:8@16@24 addr=0x1000f648f ---
// Address: 0x1000f648f
// Namespace: Global
// Name: FUN_1000f648f
// Signature: undefined FUN_1000f648f(void)


void FUN_1000f648f(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  undefined8 uVar1;
  long lVar2;
  
  uVar1 = (*(code *)PTR__objc_retain_1003f1190)(param_3);
  lVar2 = (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"indexOfObjectIdenticalTo:",param_4);
  if (lVar2 == 0x7fffffffffffffff) {
    (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"addObject:",uVar1);
  }
  else {
    (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"insertObject:atIndex:",uVar1,lVar2 + 1);
  }
  (*(code *)PTR__objc_release_1003f1188)(uVar1);
  return;
}



// --- -[ext_0x0+(ECDirectoryArrayExtensions) indexesOfArray:] types=@24@0:8@16 addr=0x10011128f ---
// Address: 0x10011128f
// Namespace: Global
// Name: FUN_10011128f
// Signature: undefined FUN_10011128f(void)


void FUN_10011128f(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  long lVar1;
  undefined *puVar2;
  undefined *puVar3;
  undefined8 uVar4;
  undefined8 uVar5;
  long lVar6;
  long lVar7;
  long lVar8;
  undefined8 local_118;
  long lStack_110;
  long *local_108;
  undefined8 uStack_100;
  undefined8 local_f8;
  undefined8 uStack_f0;
  undefined8 local_e8;
  undefined8 uStack_e0;
  undefined8 local_d0;
  undefined8 local_c8;
  undefined8 local_c0;
  undefined1 local_b8 [128];
  long local_38;
  
  puVar3 = PTR__objc_retain_1003f1190;
  local_38 = *(long *)PTR____stack_chk_guard_1003f02c8;
  local_d0 = param_1;
  uVar4 = (*(code *)PTR__objc_retain_1003f1190)(param_3);
  puVar2 = PTR__objc_msgSend_1003f1148;
  uVar5 = (*(code *)PTR__objc_msgSend_1003f1148)
                    (PTR__OBJC_CLASS___NSMutableIndexSet_1003efc40,"indexSet");
  local_c8 = _objc_retainAutoreleasedReturnValue(uVar5);
  local_118 = 0;
  lStack_110 = 0;
  local_108 = (long *)0x0;
  uStack_100 = 0;
  local_f8 = 0;
  uStack_f0 = 0;
  local_e8 = 0;
  uStack_e0 = 0;
  local_c0 = (*(code *)puVar3)(uVar4);
  lVar6 = (*(code *)puVar2)(local_c0,"countByEnumeratingWithState:objects:count:",&local_118,
                            local_b8,0x10);
  if (lVar6 != 0) {
    lVar1 = *local_108;
    do {
      lVar8 = 0;
      do {
        if (*local_108 != lVar1) {
          _objc_enumerationMutation(local_c0);
        }
        lVar7 = (*(code *)PTR__objc_msgSend_1003f1148)
                          (local_d0,"indexOfObjectIdenticalTo:",
                           *(undefined8 *)(lStack_110 + lVar8 * 8));
        if (lVar7 != 0x7fffffffffffffff) {
          (*(code *)PTR__objc_msgSend_1003f1148)(local_c8,"addIndex:",lVar7);
        }
        lVar8 = lVar8 + 1;
      } while (lVar6 != lVar8);
      lVar6 = (*(code *)PTR__objc_msgSend_1003f1148)
                        (local_c0,"countByEnumeratingWithState:objects:count:",&local_118,local_b8,
                         0x10);
    } while (lVar6 != 0);
  }
  uVar4 = local_c0;
  puVar2 = PTR__objc_release_1003f1188;
  (*(code *)PTR__objc_release_1003f1188)(local_c0);
  (*(code *)puVar2)(uVar4);
  if (*(long *)PTR____stack_chk_guard_1003f02c8 == local_38) {
    _objc_autoreleaseReturnValue(local_c8);
    return;
  }
                    /* WARNING: Subroutine does not return */
  ___stack_chk_fail();
}



// --- -[ext_0x0+(ECMaterial) setMaterialControl:appearance:] types=v32@0:8Q16Q24 addr=0x10014cbee ---
// Address: 0x10014cbee
// Namespace: Global
// Name: FUN_10014cbee
// Signature: undefined FUN_10014cbee(void)


void FUN_10014cbee(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  undefined *puVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined8 local_30;
  
  local_30 = 0;
  uVar2 = FUN_10014c685(param_3,param_4,&local_30);
  uVar3 = (*(code *)PTR__objc_retain_1003f1190)(local_30);
  puVar1 = PTR__objc_msgSend_1003f1148;
  (*(code *)PTR__objc_msgSend_1003f1148)(param_1,"setForegroundColor:",uVar2);
  (*(code *)puVar1)(param_1,"setCompositingFilter:",uVar3);
  (*(code *)PTR__objc_release_1003f1188)(uVar3);
  return;
}


