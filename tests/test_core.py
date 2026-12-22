"""Offline tests: extract only definitions, never launch UI or connect to Oracle."""
import ast
from pathlib import Path
import unittest
from unittest.mock import patch
import types,sys,os,re,time
from datetime import datetime
from io import BytesIO
import numpy as np
import pandas as pd
from openpyxl import load_workbook

def load_functions(text):
    tree=ast.parse(text)
    names={'COORDS','CAPS','REQUIRED','WRITE_DSN','WRITE_USER','WRITE_OWNER','WRITE_TABLE','DETAIL_COLUMNS'}
    funcs={'normalize','validate','parse_ids','bounds','cost','total','optimize_pool','batch_orders','excel_export','_db_value','_write_target','replace_order_batch_data'}
    selected=[]
    for node in tree.body:
        if isinstance(node,ast.Assign) and any(isinstance(t,ast.Name) and t.id in names for t in node.targets):selected.append(node)
        elif isinstance(node,ast.FunctionDef) and node.name in funcs:selected.append(node)
    ns={'np':np,'pd':pd,'datetime':datetime,'BytesIO':BytesIO,'re':re,'time':time,'os':os}
    exec(compile(ast.Module(body=selected,type_ignores=[]),'offline_definitions','exec'),ns)
    return ns

class CoreTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        root=Path(__file__).resolve().parents[1]
        cls.api=load_functions((root/'picking_batch_tool.py').read_text(encoding='utf-8'))
        cls.sample=pd.read_csv(root/'examples/synthetic_orders.csv',dtype=str)
    def test_hold_capacity_and_integrity(self):
        d,s,h,b,stats=self.api['batch_orders'](self.sample,seconds=1,starts=1)
        self.assertEqual(len(d)+len(h)+len(b),len(self.sample))
        self.assertTrue((s.order_count==s.capacity).all())
        self.assertFalse(d.ordno.duplicated().any())
        self.assertLessEqual(stats['optimized_all_groups_including_held'],stats['baseline_all_groups']+1e-8)
    def test_partial(self):
        frame=self.sample.iloc[:-1]
        d,s,h,b,_=self.api['batch_orders'](frame,tail='partial',seconds=1,starts=1)
        self.assertEqual(len(d),len(frame))
        self.assertTrue((s.order_count<=s.capacity).all())
    def test_invalid_and_duplicate(self):
        frame=self.sample.copy();frame.loc[0,'start_aisle']=None;frame.loc[1,'ordno']=frame.loc[2,'ordno']
        self.assertEqual(len(self.api['batch_orders'](frame,seconds=1,starts=1)[3]),3)
    def test_empty(self):self.assertTrue(self.api['batch_orders'](self.sample.iloc[:0])[0].empty)
    def test_perimeter_area(self):
        b=np.array([3.,5.,10.,13.])
        self.assertEqual(self.api['cost'](b,'perimeter',1,1),14)
        self.assertEqual(self.api['cost'](b,'area',1,1),12)
    def test_excel(self):
        result=self.api['batch_orders'](self.sample,seconds=1,starts=1)
        wb=load_workbook(BytesIO(self.api['excel_export'](result,{},[])))
        self.assertEqual(len(wb.sheetnames),6)
        self.assertEqual(wb['订单明细']['A2'].data_type,'s')
    def test_target_identifier(self):
        ns=self.api;saved={k:ns[k] for k in ['WRITE_DSN','WRITE_USER','WRITE_OWNER','WRITE_TABLE']}
        try:
            ns.update(WRITE_DSN='example:1521/service',WRITE_USER='TEST_USER',WRITE_OWNER='TEST_SCHEMA',WRITE_TABLE='ORDER_BATCH_DATA')
            self.assertEqual(ns['_write_target'](),'"TEST_SCHEMA"."ORDER_BATCH_DATA"')
            ns['WRITE_TABLE']='X;DROP TABLE T'
            with self.assertRaises(ValueError):ns['_write_target']()
        finally:ns.update(saved)
    def test_date_include_exclude_semantics(self):
        vals=pd.Series(pd.to_datetime(['2030-01-01','2030-01-02',None]))
        mask=vals.between(pd.Timestamp('2030-01-01'),pd.Timestamp('2030-01-01')).fillna(False)
        self.assertEqual(mask.tolist(),[True,False,False]);self.assertEqual((~mask).tolist(),[False,True,True])
    def test_mock_database_transaction(self):
        api=self.api;detail=api['batch_orders'](self.sample,seconds=1,starts=1)[0]
        numbers={'pcs','start_aisle','end_aisle','aisle_qty','start_rack_no','end_rack_no','rack_no_qty','batch_order_count','batch_capacity','batch_start_aisle','batch_end_aisle','batch_start_rack_no','batch_end_rack_no','batch_objective'}
        metadata=[(c.upper(),'DATE' if c in ('deldate','regdate') else 'NUMBER' if c in numbers else 'VARCHAR2',300,300,'C',None,None,'Y',None) for c in detail.columns]
        class Cursor:
            def __init__(self,con):self.con=con;self.rowcount=0;self.answer=None
            def __enter__(self):return self
            def __exit__(self,*a):pass
            def execute(self,q,p=None):
                self.con.commands.append(q)
                if q.startswith('SELECT temporary'):self.answer=('Y' if self.con.gtt else 'N',None)
                elif q.startswith('SELECT column_name'):self.answer=metadata
                elif q.startswith('DELETE'):self.rowcount=7;self.con.count=0
                elif q.startswith('SELECT COUNT'):self.answer=(self.con.count,)
            def fetchone(self):return self.answer
            def fetchall(self):return self.answer
            def setinputsizes(self,*a):pass
            def executemany(self,q,rows,**kw):
                if self.con.fail:raise RuntimeError('simulated insert failure')
                self.con.count+=len(rows)
        class Connection:
            def __init__(self,fail=False,gtt=False):self.fail=fail;self.gtt=gtt;self.commands=[];self.count=7;self.committed=False;self.rolled=False
            def cursor(self):return Cursor(self)
            def commit(self):self.committed=True
            def rollback(self):self.rolled=True;self.count=7
            def close(self):pass
        fake=types.ModuleType('oracledb');fake.is_thin_mode=lambda:True
        for name in ['DB_TYPE_NCLOB','DB_TYPE_CLOB','DB_TYPE_NVARCHAR','DB_TYPE_DATE','DB_TYPE_TIMESTAMP','DB_TYPE_BINARY_FLOAT','DB_TYPE_BINARY_DOUBLE','DB_TYPE_NUMBER']:setattr(fake,name,name)
        saved={k:api[k] for k in ['WRITE_DSN','WRITE_USER','WRITE_OWNER','WRITE_TABLE']}
        try:
            api.update(WRITE_DSN='example:1521/service',WRITE_USER='TEST_USER',WRITE_OWNER='TEST_SCHEMA',WRITE_TABLE='ORDER_BATCH_DATA')
            with patch.dict(sys.modules,{'oracledb':fake}):
                for fail,gtt,frame in [(False,False,detail),(True,False,detail),(False,True,detail),(False,False,detail.iloc[:0])]:
                    con=Connection(fail,gtt);fake.connect=lambda **kw:con
                    if fail or gtt:
                        with self.assertRaises(RuntimeError):api['replace_order_batch_data'](frame,'synthetic-test-only')
                        self.assertFalse(con.committed);self.assertTrue(con.rolled)
                        if gtt:self.assertFalse(any(q.startswith('DELETE') for q in con.commands))
                    else:
                        status=api['replace_order_batch_data'](frame,'synthetic-test-only')
                        self.assertTrue(con.committed);self.assertEqual(status['written'],len(frame))
        finally:api.update(saved)
if __name__=='__main__':unittest.main()
